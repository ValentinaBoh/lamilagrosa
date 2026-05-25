-- FUNCIÓN 1: Calcular subtotal en DETAIL_BILL
CREATE OR REPLACE FUNCTION public.fn_calcular_subtotal_venta()
RETURNS TRIGGER AS $TRG_SUBTOTAL_VENTA$
BEGIN
    NEW.subtotal := NEW.amount * NEW.unit_price;
    RETURN NEW;
END;
$TRG_SUBTOTAL_VENTA$ LANGUAGE PLPGSQL;

CREATE TRIGGER TRG_CALCULAR_SUBTOTAL_VENTA
BEFORE INSERT OR UPDATE ON public.detail_bill
FOR EACH ROW EXECUTE FUNCTION public.fn_calcular_subtotal_venta();

--FUNCIÓN 2: Calcular subtotal en DETAIL_BUY
CREATE OR REPLACE FUNCTION public.fn_calcular_subtotal_compra()
RETURNS TRIGGER AS $TRG_SUBTOTAL_COMPRA$
BEGIN
    NEW.subtotal := NEW.amount * NEW.price;
    RETURN NEW;
END;
$TRG_SUBTOTAL_COMPRA$ LANGUAGE PLPGSQL;

CREATE TRIGGER TRG_CALCULAR_SUBTOTAL_COMPRA
BEFORE INSERT OR UPDATE ON public.detail_buy
FOR EACH ROW EXECUTE FUNCTION public.fn_calcular_subtotal_compra();

--FUNCIÓN 3: Validar stock ANTES de vender
CREATE OR REPLACE FUNCTION public.fn_validar_stock()
RETURNS TRIGGER AS $TRG_VALIDAR_STOCK$
DECLARE
    v_stock  NUMERIC(10);
    v_nombre VARCHAR(100);
BEGIN
    SELECT stock, name
    INTO   v_stock, v_nombre
    FROM   public.product
    WHERE  product_id = NEW.product_id;

    IF v_stock IS NULL THEN
        RAISE EXCEPTION 'Producto con ID % no existe.', NEW.product_id;
    END IF;

    IF v_stock < NEW.amount THEN
        RAISE EXCEPTION
            'Stock insuficiente para "%". Disponible: % | Solicitado: %. '
            'Registre una compra primero para reponer el inventario.',
            v_nombre, v_stock, NEW.amount;
    END IF;

    RETURN NEW;
END;
$TRG_VALIDAR_STOCK$ LANGUAGE PLPGSQL;

-- Este trigger debe ejecutarse PRIMERO (antes del cálculo de subtotal)
-- PostgreSQL ejecuta los triggers BEFORE en orden alfabético por nombre,
-- por eso se nombra con A_ para que vaya primero
CREATE TRIGGER A_TRG_VALIDAR_STOCK
BEFORE INSERT ON public.detail_bill
FOR EACH ROW EXECUTE FUNCTION public.fn_validar_stock();

---- FUNCIÓN 4: Descontar stock al vender
CREATE OR REPLACE FUNCTION public.fn_actualizar_stock_venta()
RETURNS TRIGGER AS $TRG_STOCK_VENTA$
BEGIN
    UPDATE public.product
    SET    stock = stock - NEW.amount
    WHERE  product_id = NEW.product_id;

    RETURN NEW;
END;
$TRG_STOCK_VENTA$ LANGUAGE PLPGSQL;

CREATE TRIGGER TRG_ACTUALIZAR_STOCK_VENTA
AFTER INSERT ON public.detail_bill
FOR EACH ROW EXECUTE FUNCTION public.fn_actualizar_stock_venta();

--FUNCIÓN 5: Aumentar stock al comprar 
CREATE OR REPLACE FUNCTION public.fn_actualizar_stock_compra()
RETURNS TRIGGER AS $TRG_STOCK_COMPRA$
BEGIN
    UPDATE public.product
    SET    stock = stock + NEW.amount
    WHERE  product_id = NEW.product_id;

    RETURN NEW;
END;
$TRG_STOCK_COMPRA$ LANGUAGE PLPGSQL;

CREATE TRIGGER TRG_ACTUALIZAR_STOCK_COMPRA
AFTER INSERT ON public.detail_buy
FOR EACH ROW EXECUTE FUNCTION public.fn_actualizar_stock_compra();

--FUNCIÓN 6: Calcular y actualizar total en SALE_BILL
CREATE OR REPLACE FUNCTION public.fn_calcular_total_venta()
RETURNS TRIGGER AS $TRG_TOTAL_VENTA$
DECLARE
    v_sale_id INTEGER;
    v_total   NUMERIC(10,2);
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_sale_id := OLD.sale_id;
    ELSE
        v_sale_id := NEW.sale_id;
    END IF;

    SELECT COALESCE(SUM(subtotal), 0)
    INTO   v_total
    FROM   public.detail_bill
    WHERE  sale_id = v_sale_id;

    UPDATE public.sale_bill
    SET    total_price = v_total
    WHERE  sale_id = v_sale_id;

    RETURN NULL;
END;
$TRG_TOTAL_VENTA$ LANGUAGE PLPGSQL;

CREATE TRIGGER TRG_CALCULAR_TOTAL_VENTA
AFTER INSERT OR UPDATE OR DELETE ON public.detail_bill
FOR EACH ROW EXECUTE FUNCTION public.fn_calcular_total_venta();


-- FUNCIÓN 7: Calcular y actualizar total en BUY_BILL
CREATE OR REPLACE FUNCTION public.fn_calcular_total_compra()
RETURNS TRIGGER AS $TRG_TOTAL_COMPRA$
DECLARE
    v_buy_id INTEGER;
    v_total  NUMERIC(10,2);
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_buy_id := OLD.buy_id;
    ELSE
        v_buy_id := NEW.buy_id;
    END IF;

    SELECT COALESCE(SUM(subtotal), 0)
    INTO   v_total
    FROM   public.detail_buy
    WHERE  buy_id = v_buy_id;

    UPDATE public.buy_bill
    SET    total = v_total
    WHERE  buy_id = v_buy_id;

    RETURN NULL;
END;
$TRG_TOTAL_COMPRA$ LANGUAGE PLPGSQL;

CREATE TRIGGER TRG_CALCULAR_TOTAL_COMPRA
AFTER INSERT OR UPDATE OR DELETE ON public.detail_buy
FOR EACH ROW EXECUTE FUNCTION public.fn_calcular_total_compra();


