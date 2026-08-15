import { Request, Response, NextFunction } from 'express';
import { config } from '../config';

export class AppError extends Error {
  statusCode: number;
  isOperational: boolean;

  constructor(message: string, statusCode: number = 500) {
    super(message);
    this.statusCode = statusCode;
    this.isOperational = true;
    Error.captureStackTrace(this, this.constructor);
  }
}

export const errorHandler = (err: any, req: Request, res: Response, next: NextFunction) => {
  let statusCode = err.statusCode || 500;
  let message = err.isOperational ? err.message : 'Internal server error';

  // Prevent Stripe 401 (Invalid API Key) from causing frontend JWT logout
  if (statusCode === 401 && err.type && err.type.startsWith('Stripe')) {
    statusCode = 400;
    message = 'Payment Gateway Configuration Error: Invalid API Key. Please configure real keys.';
  }

  if (config.nodeEnv === 'development') {
    console.error(err);
    return res.status(statusCode).json({ error: message, stack: err.stack, details: err.message });
  }

  res.status(statusCode).json({ error: message });
};
