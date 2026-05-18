package co.symplifica.employees.dto;

import java.math.BigDecimal;
import java.time.Instant;

public record EmployeeResponse(
        Long id,
        String nombre,
        String cargo,
        BigDecimal salario,
        String ciudad,
        Instant createdAt,
        Instant updatedAt
) {
}
