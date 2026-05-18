CREATE TABLE employees (
    id         BIGSERIAL    PRIMARY KEY,
    nombre     VARCHAR(150) NOT NULL,
    cargo      VARCHAR(150) NOT NULL,
    salario    NUMERIC(12, 2) NOT NULL CHECK (salario >= 0),
    ciudad     VARCHAR(100) NOT NULL,
    created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_employees_ciudad ON employees (ciudad);
CREATE INDEX idx_employees_cargo  ON employees (cargo);
