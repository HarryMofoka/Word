-- Harden simulated USDT transfer and directory RPCs:
-- 1. Revoke unauthenticated (anon) execution on sensitive SECURITY DEFINER RPCs.
-- 2. Restrict set_my_usdt_balance to service_role only (no arbitrary self-minting).
-- 3. Enforce auth.uid() ownership of sender wallet and sufficient balance check.

REVOKE EXECUTE ON FUNCTION public.list_platform_recipients() FROM anon;
REVOKE EXECUTE ON FUNCTION public.execute_simulated_usdt_transfer(text, text, numeric, text, text, text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.set_my_usdt_balance(numeric) FROM anon, authenticated;

GRANT EXECUTE ON FUNCTION public.list_platform_recipients() TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_my_usdt_balance(numeric) TO service_role;

CREATE OR REPLACE FUNCTION public.execute_simulated_usdt_transfer(
  p_sender_address text,
  p_recipient_address text,
  p_amount numeric,
  p_network text DEFAULT 'Testnet',
  p_note text DEFAULT NULL,
  p_tx_hash text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller uuid := auth.uid();
  v_sender_bal numeric;
  v_recipient_id uuid;
  v_owns_wallet boolean := false;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'Authentication required for transfers.';
  END IF;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE EXCEPTION 'Transfer amount must be positive.';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.wallets
    WHERE user_id = v_caller
      AND lower(address) = lower(p_sender_address)
  ) INTO v_owns_wallet;

  IF NOT v_owns_wallet THEN
    RAISE EXCEPTION 'Caller does not own the specified sender wallet.';
  END IF;

  SELECT COALESCE(usdt_balance, 0) INTO v_sender_bal
  FROM public.profiles
  WHERE id = v_caller
  FOR UPDATE;

  IF v_sender_bal < p_amount THEN
    RAISE EXCEPTION 'Insufficient USDT balance.';
  END IF;

  UPDATE public.profiles
  SET usdt_balance = v_sender_bal - p_amount
  WHERE id = v_caller;

  SELECT user_id INTO v_recipient_id
  FROM public.wallets
  WHERE lower(address) = lower(p_recipient_address)
  LIMIT 1;

  IF v_recipient_id IS NOT NULL THEN
    UPDATE public.profiles
    SET usdt_balance = COALESCE(usdt_balance, 0) + p_amount
    WHERE id = v_recipient_id;
  END IF;

  RETURN jsonb_build_object(
    'ok', true,
    'sender_id', v_caller,
    'recipient_id', v_recipient_id,
    'amount', p_amount,
    'remaining_balance', v_sender_bal - p_amount
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.execute_simulated_usdt_transfer(text, text, numeric, text, text, text) TO authenticated;
