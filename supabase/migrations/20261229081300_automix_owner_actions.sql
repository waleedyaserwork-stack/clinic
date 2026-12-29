BEGIN;

CREATE OR REPLACE FUNCTION public.automix_lock_clinic(p_clinic uuid, p_yesterday date, p_paid_until date)
RETURNS date
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  v_yesterday date := (now() AT TIME ZONE 'Africa/Cairo')::date - 1;
  v_current date;
BEGIN
  IF auth.uid() IS NULL OR NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'not_allowed';
  END IF;
  IF p_yesterday IS DISTINCT FROM v_yesterday THEN
    RAISE EXCEPTION 'confirmation_date_changed';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.clinics WHERE id = p_clinic AND subscription_price > 0) THEN
    RAISE EXCEPTION 'clinic_subscription_not_configured';
  END IF;
  SELECT paid_until INTO v_current FROM public.clinic_subscription WHERE clinic_id = p_clinic FOR UPDATE;
  IF NOT FOUND OR v_current IS DISTINCT FROM p_paid_until THEN
    RAISE EXCEPTION 'subscription_changed';
  END IF;
  UPDATE public.clinic_subscription SET paid_until = v_yesterday, updated_at = now() WHERE clinic_id = p_clinic;
  RETURN v_yesterday;
END;
$$;

CREATE OR REPLACE FUNCTION public.automix_approve_proof(p_payment uuid, p_clinic uuid)
RETURNS date
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  v_payment public.subscription_payments%ROWTYPE;
  v_months integer;
  v_until date;
BEGIN
  IF auth.uid() IS NULL OR NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'not_allowed';
  END IF;
  SELECT * INTO v_payment FROM public.subscription_payments WHERE id = p_payment FOR UPDATE;
  IF NOT FOUND OR v_payment.clinic_id IS DISTINCT FROM p_clinic THEN
    RAISE EXCEPTION 'payment_not_found';
  END IF;
  IF v_payment.status IS DISTINCT FROM 'pending' THEN
    RAISE EXCEPTION 'payment_already_reviewed';
  END IF;
  IF nullif(btrim(v_payment.proof_url), '') IS NULL THEN
    RAISE EXCEPTION 'payment_has_no_proof';
  END IF;
  SELECT subscription_months INTO STRICT v_months FROM public.clinics WHERE id = p_clinic;
  INSERT INTO public.clinic_subscription (clinic_id, paid_until, updated_at)
  VALUES (p_clinic, (now() AT TIME ZONE 'Africa/Cairo')::date, now())
  ON CONFLICT (clinic_id) DO NOTHING;
  PERFORM 1 FROM public.clinic_subscription WHERE clinic_id = p_clinic FOR UPDATE;
  v_until := public.mark_subscription_paid_months(p_clinic, v_months);
  UPDATE public.subscription_payments
     SET status = 'approved', reviewed_at = now(), reviewed_by = auth.uid()
   WHERE id = p_payment;
  RETURN v_until;
END;
$$;

REVOKE ALL ON FUNCTION public.automix_lock_clinic(uuid,date,date) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.automix_approve_proof(uuid,uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.automix_lock_clinic(uuid,date,date) TO authenticated;
GRANT EXECUTE ON FUNCTION public.automix_approve_proof(uuid,uuid) TO authenticated;

COMMIT;
