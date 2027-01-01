const FREE_SHIPPING = 5_000;

export function shippingFee(cents: number): number {
  return cents > FREE_SHIPPING ? 0 : 500;
}
