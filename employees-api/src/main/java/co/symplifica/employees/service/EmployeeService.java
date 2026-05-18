package co.symplifica.employees.service;

import co.symplifica.employees.dto.EmployeeRequest;
import co.symplifica.employees.dto.EmployeeResponse;
import co.symplifica.employees.exception.EmployeeNotFoundException;
import co.symplifica.employees.mapper.EmployeeMapper;
import co.symplifica.employees.model.Employee;
import co.symplifica.employees.repository.EmployeeRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class EmployeeService {

    private final EmployeeRepository employeeRepository;

    public EmployeeService(EmployeeRepository employeeRepository) {
        this.employeeRepository = employeeRepository;
    }

    @Transactional(readOnly = true)
    public List<EmployeeResponse> findAll() {
        return employeeRepository.findAll().stream()
                .map(EmployeeMapper::toResponse)
                .toList();
    }

    @Transactional
    public EmployeeResponse create(EmployeeRequest request) {
        Employee saved = employeeRepository.save(EmployeeMapper.toEntity(request));
        return EmployeeMapper.toResponse(saved);
    }

    @Transactional
    public EmployeeResponse update(Long id, EmployeeRequest request) {
        Employee existing = employeeRepository.findById(id)
                .orElseThrow(() -> new EmployeeNotFoundException(id));

        existing.setNombre(request.nombre());
        existing.setCargo(request.cargo());
        existing.setSalario(request.salario());
        existing.setCiudad(request.ciudad());

        Employee updated = employeeRepository.saveAndFlush(existing);
        return EmployeeMapper.toResponse(updated);
    }
}
