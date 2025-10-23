CREATE TABLE IF NOT EXISTS transactions (
	id CHAR(36) PRIMARY KEY,
	card_id VARCHAR(10),
	business_id VARCHAR(10),
    timestamp DATETIME,
    amount DECIMAL(10,2),
    declined TINYINT,
    product_ids VARCHAR(50),
    user_id INT,
    lat DECIMAL(20,0),
    longitude DECIMAL(20,0)
    );
    
    
CREATE TABLE IF NOT EXISTS credit_card (
    id VARCHAR(10) PRIMARY KEY,
    user_id INT,
    iban VARCHAR(34),
    pan VARCHAR(20),
    pin SMALLINT,
    cvv SMALLINT,
    track1 VARCHAR(80),
    track2 VARCHAR(80),
    expiring_date DATE
);


CREATE TABLE IF NOT EXISTS products (
	id	INT PRIMARY KEY,
    product_name VARCHAR(50),
    price DECIMAL (10,2),
    colour CHAR (10),
    weight DECIMAL (3,1), 
    warehouse_id VARCHAR(10)
    ); 
    
  
CREATE TABLE IF NOT EXISTS european_user (
	id	INT PRIMARY KEY,
	name VARCHAR(50),
	surname VARCHAR(50),
	phone VARCHAR(25),
	email VARCHAR(100),
	birth_date DATE,
	country	VARCHAR (50),
	city VARCHAR(50),
	postal_code VARCHAR(10),
	address VARCHAR (100)
);

CREATE TABLE IF NOT EXISTS american_user (
    id INT PRIMARY KEY,
    name VARCHAR(50),
    surname VARCHAR(50),
    phone VARCHAR(25),
    email VARCHAR(100),
    birth_date DATE,
    country VARCHAR(50),
    city VARCHAR(50),
    postal_code VARCHAR(10),
    address VARCHAR(100)
);

CREATE TABLE IF NOT EXISTS company (
    company_id VARCHAR(10) PRIMARY KEY,
    company_name VARCHAR(100),
    phone VARCHAR(25),
    email VARCHAR(100),
    country VARCHAR(50),
    website VARCHAR(150)
);

# No puedo cargar los datos en la tabla 'transactions', intento establecer el problema...

# compruebo si el local_data esta abilitado en client y en server 
SHOW GLOBAL VARIABLES LIKE 'local_infile';
SHOW SESSION VARIABLES LIKE 'local_infile';

# Miro cual es el repositorio que no tiene limite de seguridad por Workbench
SHOW VARIABLES LIKE 'secure_file_priv';
# 'secure_file_priv', 'C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\'

# Permiso de usuario corriente
SHOW GRANTS FOR CURRENT_USER;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/transactions.csv'
INTO TABLE transactions
FIELDS TERMINATED BY ';'
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SELECT * FROM transactions; 

# cargo los datos en la tabla products
# problablemebte el AS DECIMAL sobra, pero igualmente para no generar error lo he puesto
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/products.csv'
INTO TABLE products
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(id,product_name,@price,colour,weight,warehouse_id)
SET price = CAST(REPLACE(@price,'$','') AS DECIMAL(10,2));

# compruebo que los dato se hayan cargado 
SELECT * FROM products;


#cargo los datos en la tanla european_user
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/european_users.csv'
INTO TABLE european_user
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(id,name,surname,phone,email,@birth_date_new,country,city,postal_code,address)
SET birth_date = STR_TO_DATE(@birth_date_new, '%b %e, %Y');

# compruebo que se hayan cargados correctamente
SELECT * FROM european_user;

# cargo los datos de la tabla credit_card
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/credit_cards.csv'
INTO TABLE credit_card
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(id,user_id,iban,pan,pin,cvv,track1,track2,@exp_new)
SET expiring_date = STR_TO_DATE(@exp_new, '%m/%d/%y');

# compruebo que el formato sea correcto
SELECT * FROM credit_card; 

# cargo los dato de la tabla company
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/companies.csv'
INTO TABLE company
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

# compruebo que este bien
SELECT * FROM company; 

# cargo los dato de la tabla american_user
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/american_users.csv'
INTO TABLE american_user
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(id,name,surname,phone,email,@birth_new,country,city,postal_code,address)
SET birth_date = STR_TO_DATE(@birth_new, '%b %e, %Y');

# compruebo que este todo correcto
SELECT * FROM american_user; 

# añado una columna en la tabla american_user con val de default 'american_user'
ALTER TABLE american_user 
ADD COLUMN user_origin VARCHAR(20)
NOT NULL 
DEFAULT 'american_user';

# compreubo que haya funcionado
SELECT * FROM american_user; 

# añado una columna en la tabla european_user de la misma forma
ALTER TABLE european_user
ADD COLUMN user_origin VARCHAR(20)
NOT NULL 
DEFAULT 'european_user';

# compruebo 
SELECT * FROM european_user; 

# finalmente creo una tabla user que una los datos de ambas tablas
CREATE TABLE IF NOT EXISTS users
AS
SELECT *
  FROM american_user
UNION ALL
SELECT *
  FROM european_user;
  
  # compruebo el resultado de 1010 raws (american) + 3990 raws (euorpean)
SELECT * FROM users; 
SELECT * FROM european_user; 

# Referencio id_user como primary key en la tabla
ALTER TABLE users
ADD PRIMARY KEY (id); 

# compruebo
DESCRIBE users; 

# creo la conneciones entre las 4 tablas, considerando la tabla transactions como fact table

ALTER TABLE transactions
ADD CONSTRAINT FK_card_id
	FOREIGN KEY (card_id) REFERENCES credit_card(id),
ADD CONSTRAINT FK_business_id
	FOREIGN KEY (business_id) REFERENCES company(company_id),
ADD CONSTRAINT FK_user_id
	FOREIGN KEY (user_id) REFERENCES users(id);
    
# Exercici 1
# Realitza una subconsulta que mostri tots els usuaris amb més de 80 transaccions utilitzant almenys 2 taules.

SELECT name, surname
FROM users u
WHERE EXISTS (
  SELECT 1
  FROM transactions t
  WHERE t.user_id = u.id
    AND t.declined = 0
  GROUP BY t.user_id
  HAVING COUNT(t.id) > 80
);

# Exercici 2
# Mostra la mitjana d'amount per IBAN de les targetes de crèdit a la companyia Donec Ltd, utilitza almenys 2 taules.

SELECT t.card_id, c.iban, COUNT(*) as tot_transactions, ROUND(avg(amount),2) as amount_media
FROM transactions t
JOIN credit_card c
ON t.card_id = c.id
JOIN company co
ON t.business_id = co.company_id
WHERE company_name = 'Donec Ltd' AND declined = 0
group by card_id, iban
order by amount_media DESC;


# Crea una nova taula que reflecteixi l'estat de les targetes de crèdit basat en si les tres últimes transaccions han estat declinades aleshores és inactiu, si almenys una no és rebutjada aleshores és actiu. Partint d’aquesta taula respon:

# creo la tabla card_status
CREATE TABLE IF NOT EXISTS card_status (
  card_id INT PRIMARY KEY,
  declined_count INT,
  is_off BOOLEAN
  );
  
  # me he dado cuenta que el valor de card_id deberia ser varchar(10) y lo modifico
  ALTER TABLE card_status
  MODIFY COLUMN card_id VARCHAR(10);
    
    
# inserto los datos e al mismo tiempo:
# 1) hago un rank por fecha 
# 2) filtro las ultimas tres transaciones
# 3) sumo las declinadas y relleno la columna is_off donde 3 declinadas = tajeta inactiva

INSERT INTO card_status (card_id, declined_count, is_off)
SELECT card_id, SUM(declined) AS declined_count,
  CASE
    WHEN SUM(declined) = 3 THEN TRUE
    ELSE FALSE
  END AS is_off
FROM (
  SELECT
    card_id, declined,
    ROW_NUMBER() OVER (PARTITION BY card_id ORDER BY timestamp DESC) AS rank_tran
  FROM transactions # aqui hago un rank con la windown function
) AS last_three
WHERE rank_tran < 4 # filtro las ultimas tres
GROUP BY card_id;

# Compruebo que los datos se hayan cargado correctamente 
SELECT * FROM card_status;

# Respondo a la pregunta: Quantes targetes estan actives?
SELECT COUNT(*)
FROM card_status
WHERE is_off = 0;


# Creo la tabla puente entre Transactions y Products
CREATE TABLE IF NOT EXISTS products_transactions (
	product_id INT,
    transaction_id CHAR(36),
    declined TINYINT,
    PRIMARY KEY (product_id,transaction_id),
    FOREIGN KEY (transaction_id) REFERENCES transactions(id),
    FOREIGN KEY (product_id) REFERENCES products(id)
  ); 

# dale una vuelta al si tener la columna declined o no

# Compruebo si hay NULL en product_ids(transactions)
SELECT COUNT(product_ids)
FROM transactions
WHERE product_ids IS NULL;

# Intento de transformar product_ids en jason array
SELECT 
  CONCAT('["', REPLACE(product_ids,' ',''),'"]') AS json_array
FROM transactions; # rescrivo product_id en formato JSON array

# Uso la jason array en una JSON_TABLE con una join, para asociar cada pruduct_id a la transaction correspondiente
SELECT t.id as transactions, trim(jt.product_id) as product_id
FROM transactions t
CROSS JOIN JSON_TABLE(CONCAT('[', REPLACE(product_ids,' ',''),']'), 
    '$[*]' COLUMNS (product_id INT PATH '$')
) AS jt;

# Inserto los datos en la tabla 
INSERT INTO  products_transactions(product_id, transaction_id, declined)
	SELECT trim(jt.product_id) as product_id, 
		t.id as transaction_id,
        t.declined as declined
	FROM transactions t
CROSS JOIN JSON_TABLE(CONCAT('[', REPLACE(product_ids,' ',''),']'), 
    '$[*]' COLUMNS (product_id INT PATH '$')
) AS jt;

#compruebo que sean 100 lineas como en products
SELECT * FROM products_transactions;

# Quito la columna declined
ALTER TABLE products_transactions
DROP COLUMN declined;

# compruebo
SELECT * FROM products_transactions; 

# respondo a la pregunta: Necessitem conèixer el nombre de vegades que s'ha venut cada producte.

SELECT p.product_name, p.id, COUNT(*) AS num_ventas
FROM products_transactions pt
JOIN products p ON p.id = pt.product_id
JOIN transactions t ON  pt.transaction_id = t.id
WHERE t.declined = 0
GROUP BY p.product_name, p.id
ORDER BY num_ventas DESC;




