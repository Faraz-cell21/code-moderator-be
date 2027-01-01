import { shippingFee } from "./shipping.ts";

export function checkout(cents: number): number {
  return cents + shippingFee(cents);
}
