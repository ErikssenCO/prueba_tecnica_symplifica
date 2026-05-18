package co.symplifica.employees.service;

import co.symplifica.employees.dto.EmployeeRequest;
import co.symplifica.employees.dto.EmployeeResponse;
import co.symplifica.employees.exception.EmployeeNotFoundException;
import co.symplifica.employees.model.Employee;
import co.symplifica.employees.repository.EmployeeRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.lang.reflect.Field;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class EmployeeServiceTest {

    @Mock
    private EmployeeRepository employeeRepository;

    @InjectMocks
    private EmployeeService employeeService;

    @Test
    void findAll_returnsListOfEmployees() {
        Employee e1 = buildEmployee(1L, "Ana", "Backend", new BigDecimal("3500.00"), "Bogotá");
        Employee e2 = buildEmployee(2L, "Luis", "Frontend", new BigDecimal("3200.00"), "Medellín");
        when(employeeRepository.findAll()).thenReturn(List.of(e1, e2));

        List<EmployeeResponse> result = employeeService.findAll();

        assertThat(result).hasSize(2);
        assertThat(result.get(0).nombre()).isEqualTo("Ana");
        assertThat(result.get(1).ciudad()).isEqualTo("Medellín");
    }

    @Test
    void create_persistsAndReturnsMappedEmployee() {
        EmployeeRequest request = new EmployeeRequest("Carla", "QA", new BigDecimal("2800.50"), "Cali");
        Employee saved = buildEmployee(10L, "Carla", "QA", new BigDecimal("2800.50"), "Cali");
        when(employeeRepository.save(any(Employee.class))).thenReturn(saved);

        EmployeeResponse response = employeeService.create(request);

        verify(employeeRepository).save(any(Employee.class));
        assertThat(response.id()).isEqualTo(10L);
        assertThat(response.nombre()).isEqualTo("Carla");
        assertThat(response.salario()).isEqualByComparingTo("2800.50");
    }

    @Test
    void update_withExistingId_modifiesFieldsAndReturnsUpdatedEmployee() {
        Employee existing = buildEmployee(7L, "Ana", "Backend", new BigDecimal("3500.00"), "Bogotá");
        EmployeeRequest request = new EmployeeRequest("Ana López", "Tech Lead", new BigDecimal("4500.00"), "Medellín");
        when(employeeRepository.findById(7L)).thenReturn(Optional.of(existing));
        when(employeeRepository.saveAndFlush(any(Employee.class))).thenAnswer(invocation -> invocation.getArgument(0));

        EmployeeResponse response = employeeService.update(7L, request);

        assertThat(response.id()).isEqualTo(7L);
        assertThat(response.nombre()).isEqualTo("Ana López");
        assertThat(response.cargo()).isEqualTo("Tech Lead");
        assertThat(response.salario()).isEqualByComparingTo("4500.00");
        assertThat(response.ciudad()).isEqualTo("Medellín");
        verify(employeeRepository).saveAndFlush(existing);
    }

    @Test
    void update_withNonExistingId_throwsEmployeeNotFoundExceptionAndDoesNotCallSave() {
        EmployeeRequest request = new EmployeeRequest("Ana", "Backend", new BigDecimal("3500.00"), "Bogotá");
        when(employeeRepository.findById(999L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> employeeService.update(999L, request))
                .isInstanceOf(EmployeeNotFoundException.class)
                .hasMessageContaining("999");

        verify(employeeRepository, never()).saveAndFlush(any());
    }

    private Employee buildEmployee(Long id, String nombre, String cargo, BigDecimal salario, String ciudad) {
        Employee e = new Employee(nombre, cargo, salario, ciudad);
        setField(e, "id", id);
        Instant now = Instant.now();
        setField(e, "createdAt", now);
        setField(e, "updatedAt", now);
        return e;
    }

    private static void setField(Object target, String fieldName, Object value) {
        try {
            Field field = target.getClass().getDeclaredField(fieldName);
            field.setAccessible(true);
            field.set(target, value);
        } catch (ReflectiveOperationException ex) {
            throw new IllegalStateException(ex);
        }
    }
}
