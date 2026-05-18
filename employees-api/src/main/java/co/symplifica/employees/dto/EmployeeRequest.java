package co.symplifica.employees.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;

public record EmployeeRequest(

        @NotBlank(message = "El nombre es obligatorio")
        @Size(max = 150, message = "El nombre no puede exceder 150 caracteres")
        String nombre,

        @NotBlank(message = "El cargo es obligatorio")
        @Size(max = 150, message = "El cargo no puede exceder 150 caracteres")
        String cargo,

        @NotNull(message = "El salario es obligatorio")
        @DecimalMin(value = "0.0", inclusive = true, message = "El salario no puede ser negativo")
        @Digits(integer = 10, fraction = 2, message = "El salario debe tener máximo 10 enteros y 2 decimales")
        BigDecimal salario,

        @NotBlank(message = "La ciudad es obligatoria")
        @Size(max = 100, message = "La ciudad no puede exceder 100 caracteres")
        String ciudad
) {
}
