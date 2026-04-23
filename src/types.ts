export interface Cash {
  availableToTrade: number;
  inPies: number;
  reservedForOrders: number;
}

export interface Investments {
  currentValue: number;
  realizedProfitLoss: number;
  totalCost: number;
  unrealizedProfitLoss: number;
}

export interface AccountInfo {
  cash: Cash;
  currency: string;
  id: number;
  investments: Investments;
  totalValue: number;
}
