CREATE OR REPLACE FUNCTION public.fn_audi_sale_bill()
RETURNS TRIGGER AS $TRG_GRABAR_AUDI_SALE_BILL$
BEGIN
    IF (TG_OP = 'UPDATE') THEN
        INSERT INTO public.audi_sale_bill (
            audit_id, sale_id, total_price, payment_method,
            sale_status, invoice_number, customer_id, employee_id,
            register_date, db_user, action
        ) VALUES (
            DEFAULT, OLD.sale_id, OLD.total_price, OLD.payment_method,
            OLD.sale_status, OLD.invoice_number, OLD.customer_id, OLD.user_id,
            CURRENT_TIMESTAMP(0), CURRENT_USER, 'U'
        );
        RETURN NEW;
    ELSIF (TG_OP = 'DELETE') THEN
        INSERT INTO public.audi_sale_bill (
            audit_id, sale_id, total_price, payment_method,
            sale_status, invoice_number, customer_id, employee_id,
            register_date, db_user, action
        ) VALUES (
            DEFAULT, OLD.sale_id, OLD.total_price, OLD.payment_method,
            OLD.sale_status, OLD.invoice_number, OLD.customer_id, OLD.user_id,
            CURRENT_TIMESTAMP(0), CURRENT_USER, 'D'
        );
        RETURN OLD;
    END IF;
END;
$TRG_GRABAR_AUDI_SALE_BILL$ LANGUAGE PLPGSQL;
 
CREATE TRIGGER TRG_GRABAR_AUDI_SALE_BILL
BEFORE UPDATE OR DELETE ON public.sale_bill
FOR EACH ROW EXECUTE FUNCTION public.fn_audi_sale_bill();

--TRIGGER 2
CREATE OR REPLACE FUNCTION public.fn_audi_product()
RETURNS TRIGGER AS $TRG_GRABAR_AUDI_PRODUCT$
BEGIN
    IF (TG_OP = 'UPDATE') THEN
        IF (OLD.sale_price <> NEW.sale_price
            OR OLD.cost_price <> NEW.cost_price
            OR OLD.stock      <> NEW.stock
            OR OLD.status     <> NEW.status) THEN
            INSERT INTO public.audi_product (
                audit_id, product_id, name,
                sale_price_old, cost_price_old, stock_old, status_old,
                register_date, db_user, action
            ) VALUES (
                DEFAULT, OLD.product_id, OLD.name,
                OLD.sale_price, OLD.cost_price, OLD.stock, OLD.status,
                CURRENT_TIMESTAMP(0), CURRENT_USER, 'U'
            );
        END IF;
        RETURN NEW;
    ELSIF (TG_OP = 'DELETE') THEN
        INSERT INTO public.audi_product (
            audit_id, product_id, name,
            sale_price_old, cost_price_old, stock_old, status_old,
            register_date, db_user, action
        ) VALUES (
            DEFAULT, OLD.product_id, OLD.name,
            OLD.sale_price, OLD.cost_price, OLD.stock, OLD.status,
            CURRENT_TIMESTAMP(0), CURRENT_USER, 'D'
        );
        RETURN OLD;
    END IF;
END;
$TRG_GRABAR_AUDI_PRODUCT$ LANGUAGE PLPGSQL;
 
CREATE TRIGGER TRG_GRABAR_AUDI_PRODUCT
BEFORE UPDATE OR DELETE ON public.product
FOR EACH ROW EXECUTE FUNCTION public.fn_audi_product();