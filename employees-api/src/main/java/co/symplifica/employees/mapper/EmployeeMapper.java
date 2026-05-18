package co.symplifica.employees.mapper;

import co.symplifica.employees.dto.EmployeeRequest;
import co.symplifica.employees.dto.EmployeeResponse;
import co.symplifica.employees.model.Employee;

public final class EmployeeMapper {

    private EmployeeMapper() {
    }

    public static Employee toEntity(EmployeeRequest request) {
        return new Employee(
                request.nombre(),
                request.cargo(),
                request.salario(),
                request.ciudad()
        );
    }

    public static EmployeeResponse toResponse(Employee employee) {
        return new EmployeeResponse(
                employee.getId(),
                employee.getNombre(),
                employee.getCargo(),
                employee.getSalario(),
                employee.getCiudad(),
                employee.getCreatedAt(),
                employee.getUpdatedAt()
        );
    }
}
