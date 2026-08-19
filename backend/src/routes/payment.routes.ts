import { Router } from 'express';
import { authenticate, AuthRequest, requireRole } from '../middleware/auth';
import { query } from '../db';

const router = Router();

// ── Helper: generate fake transaction ID ──────────────────────────────────────
function generateTxnId(): string {
  const num = Math.floor(10000000 + Math.random() * 90000000);
  return `TXN-${num}`;
}

// ── Helper: detect card type from card number ─────────────────────────────────
function detectCardType(cardNumber: string): string {
  const cleaned = cardNumber.replace(/\s/g, '');
  if (cleaned.startsWith('4')) return 'Visa';
  if (cleaned.startsWith('5') || cleaned.startsWith('2')) return 'Mastercard';
  if (cleaned.startsWith('3')) return 'Amex';
  return 'Visa';
}

// ── 1. GET /payments/saved-card — Check if user has a saved card ──────────────
router.get('/saved-card', authenticate, async (req: AuthRequest, res, next) => {
  try {
    const userId = req.user!.id;
    const role = req.user!.activeRole || req.user!.roles?.[0] || 'tenant';
    const result = await query(
      'SELECT * FROM saved_cards WHERE user_id = $1 AND role = $2',
      [userId, role]
    );
    if (result.rows.length > 0) {
      res.json({ success: true, hasCard: true, card: result.rows[0] });
    } else {
      res.json({ success: true, hasCard: false, card: null });
    }
  } catch (e) { next(e); }
});

// ── 2. POST /payments/saved-card — Save card after first payment ──────────────
router.post('/saved-card', authenticate, async (req: AuthRequest, res, next) => {
  try {
    const userId = req.user!.id;
    const role = req.user!.activeRole || req.user!.roles?.[0] || 'tenant';
    const { cardholderName, cardNumber, cardExpiry } = req.body;

    if (!cardholderName || !cardNumber || !cardExpiry) {
      return res.status(400).json({ success: false, message: 'Card details are required' });
    }

    const cleaned = cardNumber.replace(/\s/g, '');
    const last4 = cleaned.slice(-4);
    const cardType = detectCardType(cleaned);

    // Upsert: if card exists update it, else insert
    const result = await query(
      `INSERT INTO saved_cards (user_id, role, cardholder_name, card_last4, card_expiry, card_type)
       VALUES ($1, $2, $3, $4, $5, $6)
       ON CONFLICT (user_id, role) DO UPDATE SET
         cardholder_name = EXCLUDED.cardholder_name,
         card_last4 = EXCLUDED.card_last4,
         card_expiry = EXCLUDED.card_expiry,
         card_type = EXCLUDED.card_type,
         updated_at = NOW()
       RETURNING *`,
      [userId, role, cardholderName, last4, cardExpiry, cardType]
    );
    res.json({ success: true, card: result.rows[0] });
  } catch (e) { next(e); }
});

// ── 3. PUT /payments/saved-card — Update (change) saved card ─────────────────
router.put('/saved-card', authenticate, async (req: AuthRequest, res, next) => {
  try {
    const userId = req.user!.id;
    const role = req.user!.activeRole || req.user!.roles?.[0] || 'tenant';
    const { cardholderName, cardNumber, cardExpiry } = req.body;

    if (!cardholderName || !cardNumber || !cardExpiry) {
      return res.status(400).json({ success: false, message: 'Card details are required' });
    }

    const cleaned = cardNumber.replace(/\s/g, '');
    const last4 = cleaned.slice(-4);
    const cardType = detectCardType(cleaned);

    const result = await query(
      `UPDATE saved_cards SET
         cardholder_name = $1, card_last4 = $2, card_expiry = $3,
         card_type = $4, updated_at = NOW()
       WHERE user_id = $5 AND role = $6
       RETURNING *`,
      [cardholderName, last4, cardExpiry, cardType, userId, role]
    );

    if (result.rows.length === 0) {
      // Insert if doesn't exist yet
      const insertResult = await query(
        `INSERT INTO saved_cards (user_id, role, cardholder_name, card_last4, card_expiry, card_type)
         VALUES ($1, $2, $3, $4, $5, $6) RETURNING *`,
        [userId, role, cardholderName, last4, cardExpiry, cardType]
      );
      return res.json({ success: true, card: insertResult.rows[0] });
    }
    res.json({ success: true, card: result.rows[0] });
  } catch (e) { next(e); }
});

// ── 4. POST /payments/process — Process any fake payment ─────────────────────
router.post('/process', authenticate, async (req: AuthRequest, res, next) => {
  try {
    const userId = req.user!.id;
    const role = req.user!.activeRole || req.user!.roles?.[0] || 'tenant';
    const {
      paymentType,
      amount,
      description,
      cardLast4,
      metadata,
    } = req.body;

    if (!paymentType || !amount || amount <= 0) {
      return res.status(400).json({ success: false, message: 'Payment type and valid amount are required' });
    }

    const fakeTxnId = generateTxnId();

    const result = await query(
      `INSERT INTO payments (user_id, role, payment_type, amount, status, fake_transaction_id, card_last4, description, metadata)
       VALUES ($1, $2, $3, $4, 'paid', $5, $6, $7, $8)
       RETURNING *`,
      [
        userId,
        role,
        paymentType,
        amount,
        fakeTxnId,
        cardLast4 || null,
        description || null,
        JSON.stringify(metadata || {}),
      ]
    );

    res.json({
      success: true,
      payment: result.rows[0],
      transactionId: fakeTxnId,
    });
  } catch (e) { next(e); }
});

// ── 5. GET /payments/history — Get payment history ────────────────────────────
router.get('/history', authenticate, async (req: AuthRequest, res, next) => {
  try {
    const userId = req.user!.id;
    const result = await query(
      'SELECT * FROM payments WHERE user_id = $1 ORDER BY created_at DESC',
      [userId]
    );
    res.json({ success: true, data: result.rows });
  } catch (e) { next(e); }
});

// ── 6. GET /payments/check/:type — Check if user has paid a specific one-time fee
router.get('/check/:type', authenticate, async (req: AuthRequest, res, next) => {
  try {
    const userId = req.user!.id;
    const paymentType = req.params.type;
    const result = await query(
      `SELECT COUNT(*) as count FROM payments
       WHERE user_id = $1 AND payment_type = $2 AND status = 'paid'`,
      [userId, paymentType]
    );
    const hasPaid = parseInt(result.rows[0]?.count || '0') > 0;
    res.json({ success: true, hasPaid });
  } catch (e) { next(e); }
});

// ── Legacy endpoints — kept for compatibility, redirect to fake system ─────────
// GET /payments/cards — returns saved card as "cards" array for old frontend code
router.get('/cards', authenticate, async (req: AuthRequest, res, next) => {
  try {
    const userId = req.user!.id;
    const role = req.user!.activeRole || req.user!.roles?.[0] || 'tenant';
    const result = await query('SELECT * FROM saved_cards WHERE user_id = $1 AND role = $2', [userId, role]);
    const card = result.rows[0];
    if (card) {
      res.json({
        status: 'success',
        cards: [{
          id: card.id,
          brand: card.card_type,
          last4: card.card_last4,
          is_default: true,
          cardholder_name: card.cardholder_name,
          exp: card.card_expiry,
        }]
      });
    } else {
      res.json({ status: 'success', cards: [] });
    }
  } catch (e) { next(e); }
});

export { router as paymentRouter };
