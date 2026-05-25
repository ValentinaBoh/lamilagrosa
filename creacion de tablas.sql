--Limpiar tablas (orden inverso de dependencia)

DROP TABLE IF EXISTS public.audi_sale_bill CASCADE;
DROP TABLE IF EXISTS public.audi_product   CASCADE;
DROP TABLE IF EXISTS public.detail_bill    CASCADE;
DROP TABLE IF EXISTS public.detail_buy     CASCADE;
DROP TABLE IF EXISTS public.sale_bill      CASCADE;
DROP TABLE IF EXISTS public.buy_bill       CASCADE;
DROP TABLE IF EXISTS public.customer       CASCADE;
DROP TABLE IF EXISTS public.product        CASCADE;
DROP TABLE IF EXISTS public.supplier       CASCADE;
DROP TABLE IF EXISTS public.employee       CASCADE;

--TABLA EMPLEADO

CREATE TABLE public.employee (
    user_id      SERIAL,
    first_name    VARCHAR(50)   NOT NULL,
    last_name     VARCHAR(50)   NOT NULL,
    phone         NUMERIC(20)   NOT NULL,
    role          VARCHAR(50),
    email         VARCHAR(100),
    register_date TIMESTAMP     DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_EMPLOYEE  PRIMARY KEY (user_id),
    CONSTRAINT UQ_EMP_EMAIL UNIQUE (email),
    CONSTRAINT CK_EMP_ROLE  CHECK (role IN
        ('administrador','cajero','cocinero','inventario'))
);
 
--TABLA PROVEEDOR

CREATE TABLE public.supplier (
    supplier_id     SERIAL, 
    supplier_name   VARCHAR(100)  NOT NULL,
    email           VARCHAR(100)  NOT NULL,
    phone           VARCHAR(20)   NOT NULL,
    address         VARCHAR(200),
    company_name    VARCHAR(500),
    CONSTRAINT PK_SUPPLIER  PRIMARY KEY (supplier_id),
    CONSTRAINT UQ_SUP_EMAIL UNIQUE (email)
);

--TABLA PRODUCTO

CREATE TABLE public.product (
    product_id      SERIAL, 
    name            VARCHAR(100)  NOT NULL,
    category        VARCHAR(100)  NOT NULL,
    sale_price      NUMERIC(10,2) NOT NULL,
    cost_price      NUMERIC(10,2) NOT NULL,
    stock           NUMERIC(10)   NOT NULL DEFAULT 0,
    description     VARCHAR(500),
    register_date   TIMESTAMP  DEFAULT CURRENT_TIMESTAMP,
    status          CHAR(1)       NOT NULL DEFAULT 'A',
    CONSTRAINT PK_PRODUCT    PRIMARY KEY (product_id),
    CONSTRAINT CK_PROD_SALE_PRICE CHECK (sale_price > 0),
    CONSTRAINT CK_PROD_COST_PRICE  CHECK (cost_price >= 0),
    CONSTRAINT CK_PROD_STOCK CHECK (stock >= 0),
    CONSTRAINT CK_PROD_STATUS  CHECK (status IN ('A','I'))
);

--TABLA CLIENTE

CREATE TABLE public.customer (
    customer_id     SERIAL,
    first_name      VARCHAR(50)  NOT NULL,
    last_name       VARCHAR(50)  NOT NULL,
    phone           VARCHAR(20)  NOT NULL,
    email           VARCHAR(100),
    address         VARCHAR(200),
    register_date   TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_CUSTOMER      PRIMARY KEY (customer_id), 
    CONSTRAINT UQ_CUSTOMER_EMAIL UNIQUE (email)
);

--TABLA FACTURA DE COMPRA (PROVEEDOR)

CREATE TABLE public.buy_bill (
    buy_id              SERIAL,
    purchase_date   TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    total               NUMERIC(10,2) NOT NULL,
    supplier_id         INTEGER       NOT NULL,
    user_id             INTEGER       NOT NULL,
    CONSTRAINT PK_BUY_BILL PRIMARY KEY (buy_id),
    CONSTRAINT FK_SUP_BUY FOREIGN KEY (supplier_id)
    REFERENCES public.supplier(supplier_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_EMP_BUY FOREIGN KEY (user_id)
    REFERENCES public.employee(user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT CK_TOTAL  CHECK (total > 0)
);

--TABLA DETALLE DE COMPRA

CREATE TABLE public.detail_buy (
    line_item_id        SERIAL,
    buy_id              INTEGER       NOT NULL,
    product_id          INTEGER       NOT NULL,
    amount              NUMERIC(10) NOT NULL,
    price               NUMERIC(10,2) NOT NULL,
    subtotal            NUMERIC(10,2) NOT NULL,
    CONSTRAINT PK_DETAIL_BUY  PRIMARY KEY (line_item_id, buy_id),
    CONSTRAINT FK_BUY_DBUY  FOREIGN KEY (buy_id) REFERENCES public.buy_bill(buy_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_PROD_DBUY  FOREIGN KEY (product_id) REFERENCES public.product(product_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT CK_DBY_AMOUNT   CHECK (amount > 0),
    CONSTRAINT CK_DBY_PRICE    CHECK (price > 0),
    CONSTRAINT CK_DBY_SUBTOTAL CHECK (subtotal > 0)
);


--TABLA FACTURA VENTA (CLIENTE)

CREATE TABLE public.sale_bill (
    sale_id             SERIAL,
    purchase_date       TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    total_price         NUMERIC(10,2) NOT NULL,
    payment_method      VARCHAR(30),
	invoice_number      VARCHAR(30)   NOT NULL,
    sale_status         VARCHAR(20)   NOT NULL DEFAULT 'activa',
    customer_id         INTEGER       NOT NULL,
    user_id             INTEGER       NOT NULL,
    CONSTRAINT PK_SALE_BILL   PRIMARY KEY (sale_id),
    CONSTRAINT FK_CUST_SALE   FOREIGN KEY (customer_id) REFERENCES public.customer(customer_id)
	ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_EMP_SALE    FOREIGN KEY (user_id) REFERENCES public.employee(user_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
	CONSTRAINT UQ_INVOICE_NUMBER   UNIQUE (invoice_number),
    CONSTRAINT CK_PAYMENT  CHECK (payment_method IN
        ('efectivo','tarjeta_credito','tarjeta_debito','transferencia','nequi','daviplata')),
    CONSTRAINT CK_STATUS   CHECK (sale_status IN ('activa','anulada','pendiente')),
    CONSTRAINT CK_TOTAL    CHECK (total_price >= 0)
);

--TABLA DETALLE DE LA VENTA

CREATE TABLE public.detail_bill (
    line_item_id       SERIAL,
    amount             NUMERIC(10)     NOT NULL,
    unit_price         NUMERIC(10,2)   NOT NULL,
    subtotal           NUMERIC(10,2)   NOT NULL,
    sale_id INTEGER   NOT NULL,
    product_id INTEGER  NOT NULL,
    CONSTRAINT PK_DETAIL_BILL PRIMARY KEY (line_item_id, sale_id),
    CONSTRAINT FK_SALE_BILL_DETAIL_BILL FOREIGN KEY (sale_id) REFERENCES public.sale_bill(sale_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT DETAIL_BILL_PRODUCT_FK   FOREIGN KEY (product_id) REFERENCES public.product(product_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT CK_AMOUNT   CHECK (amount > 0),
    CONSTRAINT CK_PRICE    CHECK (unit_price > 0),
    CONSTRAINT CK_SUBTOTAL CHECK (subtotal > 0)
);

-- ÍNDICES de optimización para reportes frecuentes 

CREATE INDEX IDX_SALE_DATE  ON public.sale_bill   (purchase_date);
CREATE INDEX IDX_SALE_CUST  ON public.sale_bill   (customer_id);
CREATE INDEX IDX_SALE_EMP   ON public.sale_bill   (user_id);
CREATE INDEX IDX_DBILL_SALE ON public.detail_bill (sale_id);
CREATE INDEX IDX_DBILL_PROD ON public.detail_bill (product_id);
CREATE INDEX IDX_BUY_DATE   ON public.buy_bill    (purchase_date);
CREATE INDEX IDX_DBUY_BUY   ON public.detail_buy  (buy_id);
CREATE INDEX IDX_DBUY_PROD  ON public.detail_buy  (product_id);
CREATE INDEX IDX_PROD_STAT  ON public.product     (status);

-- TABLAS DE AUDITORÍA

CREATE TABLE public.audi_sale_bill (
    audit_id        SERIAL,
    sale_id         INTEGER,
    total_price     NUMERIC(10,2),
    payment_method  VARCHAR(30),
    sale_status     VARCHAR(20),
    invoice_number  VARCHAR(30),
    customer_id     INTEGER,
    employee_id     INTEGER,
    register_date   TIMESTAMP,
    db_user         VARCHAR(50),
    action          CHAR(1),
    CONSTRAINT PK_AUDI_SALE_BILL PRIMARY KEY (audit_id),
    CONSTRAINT CK_AUDI_SB_ACTION CHECK (action IN ('U','D'))
);

CREATE TABLE public.audi_product (
    audit_id        SERIAL,
    product_id      INTEGER,
    name            VARCHAR(100),
    sale_price_old  NUMERIC(10,2),
    cost_price_old  NUMERIC(10,2),
    stock_old       NUMERIC(10),
    status_old      CHAR(1),
    register_date   TIMESTAMP,
    db_user         VARCHAR(50),
    action          CHAR(1),
    CONSTRAINT PK_AUDI_PRODUCT    PRIMARY KEY (audit_id),
    CONSTRAINT CK_AUDI_PROD_ACTION CHECK (action IN ('U','D'))
);