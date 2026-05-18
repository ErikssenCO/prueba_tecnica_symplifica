package co.symplifica.employees.repository;

import co.symplifica.employees.model.Employee;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.jdbc.AutoConfigureTestDatabase;
import org.springframework.boot.test.autoconfigure.orm.jpa.DataJpaTest;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

@DataJpaTest
@AutoConfigureTestDatabase
class EmployeeRepositoryTest {

    @Autowired
    private EmployeeRepository employeeRepository;

    @Test
    void saveAndFindAll_persistsFieldsAndTimestamps() {
        Employee employee = new Employee("Ana", "Backend", new BigDecimal("3500.00"), "Bogotá");

        Employee saved = employeeRepository.save(employee);

        assertThat(saved.getId()).isNotNull();
        assertThat(saved.getCreatedAt()).isNotNull();
        assertThat(saved.getUpdatedAt()).isNotNull();

        List<Employee> all = employeeRepository.findAll();
        assertThat(all).hasSize(1);
        assertThat(all.get(0).getNombre()).isEqualTo("Ana");
        assertThat(all.get(0).getSalario()).isEqualByComparingTo("3500.00");
    }

    @Test
    void saveAndFlush_afterUpdate_updatesUpdatedAtButPreservesCreatedAt() throws InterruptedException {
        Employee employee = employeeRepository.saveAndFlush(
                new Employee("Ana", "Backend", new BigDecimal("3500.00"), "Bogotá"));
        Instant createdAt = employee.getCreatedAt();
        Instant updatedAtBefore = employee.getUpdatedAt();

        Thread.sleep(10);

        employee.setCargo("Tech Lead");
        Employee updated = employeeRepository.saveAndFlush(employee);

        assertThat(updated.getCreatedAt()).isEqualTo(createdAt);
        assertThat(updated.getUpdatedAt()).isAfter(updatedAtBefore);
    }
}
