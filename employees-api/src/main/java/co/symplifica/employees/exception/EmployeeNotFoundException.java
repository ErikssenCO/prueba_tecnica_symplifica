package co.symplifica.employees.exception;

public class EmployeeNotFoundException extends RuntimeException {

    public EmployeeNotFoundException(Long id) {
        super("No se encontró el empleado con id " + id);
    }
}
