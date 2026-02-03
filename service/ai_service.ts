import vision from '@google-cloud/vision';
import OpenAI from 'openai';
import { logger } from '../utils/logger';
import { AppError } from '../utils/AppError';

interface ReceiptItem {
  name: string;
  price: number;
  quantity: number;
  category: string;
  isShared: boolean;
  assignedTo: string[]; // User IDs
}

interface ReceiptData {
  merchantName: string;
  date: string;
  total: number;
  subtotal: number;
  tax: number;
  tip?: number;
  items: ReceiptItem[];
  currency: string;
}

interface NegotiatorMessage {
  tone: 'chill' | 'firm' | 'joker';
  debtorName: string;
  amount: number;
  daysPastDue: number;
  expenseDescription: string;
}

export class AIService {
  private visionClient: vision.ImageAnnotatorClient;
  private openai: OpenAI;

  constructor() {
    // Initialize Google Cloud Vision
    this.visionClient = new vision.ImageAnnotatorClient({
      keyFilename: process.env.GOOGLE_APPLICATION_CREDENTIALS
    });

    // Initialize OpenAI
    this.openai = new OpenAI({
      apiKey: process.env.OPENAI_API_KEY
    });
  }

  /**
   * Extract text from receipt image using Google Cloud Vision OCR
   */
  private async extractTextFromImage(imageBuffer: Buffer): Promise<string> {
    try {
      const [result] = await this.visionClient.textDetection(imageBuffer);
      const detections = result.textAnnotations;
      
      if (!detections || detections.length === 0) {
        throw new AppError('No text found in image', 400);
      }

      // First annotation contains all text
      return detections[0].description || '';
    } catch (error) {
      logger.error('OCR extraction failed:', error);
      throw new AppError('Failed to extract text from receipt', 500);
    }
  }

  /**
   * Parse receipt text using GPT-4 to extract structured data
   */
  public async parseReceipt(imageBuffer: Buffer): Promise<ReceiptData> {
    try {
      // Step 1: Extract text using OCR
      const receiptText = await this.extractTextFromImage(imageBuffer);
      
      logger.info('Extracted receipt text:', receiptText);

      // Step 2: Use GPT-4 to structure the data
      const prompt = `You are a receipt parsing expert. Analyze this receipt text and extract structured data.

Receipt Text:
${receiptText}

Please return a JSON object with this exact structure:
{
  "merchantName": "name of the store/restaurant",
  "date": "YYYY-MM-DD",
  "subtotal": 0.00,
  "tax": 0.00,
  "tip": 0.00,
  "total": 0.00,
  "currency": "USD",
  "items": [
    {
      "name": "item name",
      "price": 0.00,
      "quantity": 1,
      "category": "food|drink|groceries|other"
    }
  ]
}

IMPORTANT:
- All prices should be numbers, not strings
- If you can't find a value, use null
- Be precise with item extraction
- Categorize items appropriately
- Return ONLY valid JSON, no other text`;

      const completion = await this.openai.chat.completions.create({
        model: process.env.OPENAI_MODEL || 'gpt-4o-mini',
        messages: [
          {
            role: 'system',
            content: 'You are a precise receipt parser that returns only valid JSON.'
          },
          {
            role: 'user',
            content: prompt
          }
        ],
        temperature: 0.1, // Low temperature for consistency
        response_format: { type: 'json_object' }
      });

      const responseText = completion.choices[0].message.content;
      
      if (!responseText) {
        throw new AppError('Failed to parse receipt', 500);
      }

      const parsedData = JSON.parse(responseText);

      // Add default isShared and assignedTo to items
      const itemsWithDefaults = parsedData.items.map((item: any) => ({
        ...item,
        isShared: true, // Default to shared
        assignedTo: [] // Will be filled by smart assignment
      }));

      return {
        ...parsedData,
        items: itemsWithDefaults
      };
    } catch (error) {
      logger.error('Receipt parsing failed:', error);
      throw new AppError('Failed to parse receipt', 500);
    }
  }

  /**
   * Smart assignment of items to group members
   * Uses AI to determine who likely ordered what based on context
   */
  public async smartAssignItems(
    receiptData: ReceiptData,
    groupMembers: Array<{ id: string; name: string; preferences?: string[] }>,
    context?: string
  ): Promise<ReceiptData> {
    try {
      const prompt = `You are helping split a bill among friends. Based on the items and group members, suggest who should be assigned to each item.

Receipt Items:
${JSON.stringify(receiptData.items, null, 2)}

Group Members:
${groupMembers.map(m => `- ${m.name} (ID: ${m.id})`).join('\n')}

Context: ${context || 'Casual dining with friends'}

For each item, determine:
1. Is it likely shared by everyone? (pizza, appetizers, etc.)
2. Or is it personal? (specific drinks, desserts)
3. If shared, assign to all members
4. If personal, try to guess who ordered it based on context or mark as "unassigned"

Return a JSON array where each element is:
{
  "itemIndex": 0,
  "isShared": true/false,
  "assignedTo": ["user_id_1", "user_id_2"],
  "reasoning": "brief explanation"
}

Return ONLY valid JSON array.`;

      const completion = await this.openai.chat.completions.create({
        model: process.env.OPENAI_MODEL || 'gpt-4o-mini',
        messages: [
          {
            role: 'system',
            content: 'You are a smart bill-splitting assistant. Return only valid JSON.'
          },
          {
            role: 'user',
            content: prompt
          }
        ],
        temperature: 0.3,
        response_format: { type: 'json_object' }
      });

      const responseText = completion.choices[0].message.content;
      if (!responseText) {
        throw new AppError('Failed to assign items', 500);
      }

      const assignments = JSON.parse(responseText);

      // Apply assignments to receipt data
      const updatedItems = receiptData.items.map((item, index) => {
        const assignment = assignments.assignments?.find(
          (a: any) => a.itemIndex === index
        );
        
        if (assignment) {
          return {
            ...item,
            isShared: assignment.isShared,
            assignedTo: assignment.assignedTo
          };
        }
        
        return item;
      });

      return {
        ...receiptData,
        items: updatedItems
      };
    } catch (error) {
      logger.error('Smart assignment failed:', error);
      // Return original data if AI fails
      return receiptData;
    }
  }

  /**
   * Generate payment reminder message with personality
   * The "Negotiator Bot" feature
   */
  public async generateReminderMessage(
    params: NegotiatorMessage
  ): Promise<string> {
    const { tone, debtorName, amount, daysPastDue, expenseDescription } = params;

    const tonePrompts = {
      chill: `You are a chill, friendly roommate. Generate a casual, non-pushy reminder about money owed. 
             Use casual language, maybe a friendly emoji. Keep it light and understanding.
             Example vibe: "Hey! Just a friendly reminder about..." 
             No pressure, just keeping track of things.`,
      
      firm: `You are a professional but firm landlord. Generate a direct, business-like reminder about payment.
             Be polite but clear that payment is expected. Use professional language.
             Example vibe: "This is a reminder that payment for..." 
             Respectful but no-nonsense.`,
      
      joker: `You are a funny friend who uses memes and humor to remind about money owed.
              Generate a lighthearted, funny reminder. You can reference popular memes or jokes.
              Example vibe: "Bro really said he'd pay me back and then..." 
              Funny but still gets the point across. Keep it friendly, not mean.`
    };

    const basePrompt = `Generate a payment reminder message with the following details:
- Debtor's name: ${debtorName}
- Amount owed: $${amount.toFixed(2)}
- Days past due: ${daysPastDue}
- Expense: ${expenseDescription}

${tonePrompts[tone]}

Keep the message under 160 characters (SMS length). Return ONLY the message text, no quotes or extra formatting.`;

    try {
      const completion = await this.openai.chat.completions.create({
        model: process.env.OPENAI_MODEL || 'gpt-4o-mini',
        messages: [
          {
            role: 'system',
            content: 'You are a creative message writer. Return only the message text.'
          },
          {
            role: 'user',
            content: basePrompt
          }
        ],
        temperature: 0.7, // Higher for creativity
        max_tokens: 100
      });

      const message = completion.choices[0].message.content?.trim() || '';
      
      return message;
    } catch (error) {
      logger.error('Failed to generate reminder message:', error);
      
      // Fallback messages if AI fails
      const fallbacks = {
        chill: `Hey ${debtorName}! Just a friendly reminder about the $${amount.toFixed(2)} for ${expenseDescription}. No rush! 😊`,
        firm: `Hello ${debtorName}. This is a reminder that payment of $${amount.toFixed(2)} for ${expenseDescription} is ${daysPastDue} days overdue.`,
        joker: `${debtorName}, my wallet misses that $${amount.toFixed(2)} from ${expenseDescription}. Come back soon! 😂`
      };
      
      return fallbacks[tone];
    }
  }

  /**
   * Generate spending insights for monthly "Wrapped" feature
   */
  public async generateSpendingInsights(
    userId: string,
    expenses: Array<{
      category: string;
      amount: number;
      description: string;
    }>,
    totalSpent: number
  ): Promise<{
    summary: string;
    funFact: string;
    topCategory: string;
    comparison: string;
  }> {
    try {
      const categoryTotals = expenses.reduce((acc, exp) => {
        acc[exp.category] = (acc[exp.category] || 0) + exp.amount;
        return acc;
      }, {} as Record<string, number>);

      const topCategory = Object.entries(categoryTotals)
        .sort(([, a], [, b]) => b - a)[0];

      const prompt = `Generate a fun, engaging monthly spending summary for a user:

Total spent: $${totalSpent.toFixed(2)}
Top category: ${topCategory[0]} ($${topCategory[1].toFixed(2)})
Number of expenses: ${expenses.length}

Category breakdown:
${Object.entries(categoryTotals)
  .map(([cat, amt]) => `- ${cat}: $${amt.toFixed(2)}`)
  .join('\n')}

Generate:
1. A brief, engaging summary (1-2 sentences)
2. A fun fact or observation (be creative and humorous!)
3. A comparison (e.g., "You're in the top 5% of taco lovers in your city")

Return as JSON:
{
  "summary": "...",
  "funFact": "...",
  "comparison": "..."
}`;

      const completion = await this.openai.chat.completions.create({
        model: process.env.OPENAI_MODEL || 'gpt-4o-mini',
        messages: [
          {
            role: 'system',
            content: 'You are a witty financial analyst who makes spending data fun and engaging.'
          },
          {
            role: 'user',
            content: prompt
          }
        ],
        temperature: 0.8,
        response_format: { type: 'json_object' }
      });

      const insights = JSON.parse(completion.choices[0].message.content || '{}');

      return {
        summary: insights.summary,
        funFact: insights.funFact,
        topCategory: topCategory[0],
        comparison: insights.comparison
      };
    } catch (error) {
      logger.error('Failed to generate spending insights:', error);
      
      // Return basic insights if AI fails
      const topCat = Object.entries(
        expenses.reduce((acc, exp) => {
          acc[exp.category] = (acc[exp.category] || 0) + exp.amount;
          return acc;
        }, {} as Record<string, number>)
      ).sort(([, a], [, b]) => b - a)[0];

      return {
        summary: `You spent $${totalSpent.toFixed(2)} this month across ${expenses.length} expenses.`,
        funFact: `Your go-to category was ${topCat[0]}!`,
        topCategory: topCat[0],
        comparison: 'Keep tracking to unlock more insights!'
      };
    }
  }
}