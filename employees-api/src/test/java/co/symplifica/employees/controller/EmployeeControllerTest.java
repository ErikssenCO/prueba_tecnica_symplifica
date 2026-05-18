package co.symplifica.employees.controller;

import co.symplifica.employees.dto.EmployeeRequest;
import co.symplifica.employees.dto.EmployeeResponse;
import co.symplifica.employees.exception.EmployeeNotFoundException;
import co.symplifica.employees.exception.GlobalExceptionHandler;
import co.symplifica.employees.service.EmployeeService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(EmployeeController.class)
@Import(GlobalExceptionHandler.class)
class EmployeeControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @MockitoBean
    private EmployeeService employeeService;

    @Test
    void getEmployees_devuelve200YLista() throws Exception {
        EmployeeResponse response = new EmployeeResponse(
                1L, "Ana", "Backend", new BigDecimal("3500.00"), "Bogotá", Instant.now(), Instant.now());
        when(employeeService.findAll()).thenReturn(List.of(response));

        mockMvc.perform(get("/api/employees"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$").isArray())
                .andExpect(jsonPath("$[0].id").value(1))
                .andExpect(jsonPath("$[0].nombre").value("Ana"))
                .andExpect(jsonPath("$[0].ciudad").value("Bogotá"));
    }

    @Test
    void postEmployee_conPayloadValido_devuelve201() throws Exception {
        EmployeeRequest request = new EmployeeRequest("Carla", "QA", new BigDecimal("2800.50"), "Cali");
        EmployeeResponse response = new EmployeeResponse(
                10L, "Carla", "QA", new BigDecimal("2800.50"), "Cali", Instant.now(), Instant.now());
        when(employeeService.create(any(EmployeeRequest.class))).thenReturn(response);

        mockMvc.perform(post("/api/employees")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(10))
                .andExpect(jsonPath("$.nombre").value("Carla"))
                .andExpect(jsonPath("$.cargo").value("QA"));
    }

    @Test
    void postEmployee_conNombreVacio_devuelve400() throws Exception {
        String invalidJson = """
                {"nombre":"","cargo":"QA","salario":1000.00,"ciudad":"Cali"}
                """;

        mockMvc.perform(post("/api/employees")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(invalidJson))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.status").value(400))
                .andExpect(jsonPath("$.fieldErrors[?(@.field=='nombre')]").exists());
    }

    @Test
    void postEmployee_conSalarioNegativo_devuelve400() throws Exception {
        String invalidJson = """
                {"nombre":"Carla","cargo":"QA","salario":-50.00,"ciudad":"Cali"}
                """;

        mockMvc.perform(post("/api/employees")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(invalidJson))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.fieldErrors[?(@.field=='salario')]").exists());
    }

    @Test
    void putEmployee_conPayloadValido_devuelve200() throws Exception {
        EmployeeRequest request = new EmployeeRequest("Ana López", "Tech Lead", new BigDecimal("4500.00"), "Medellín");
        EmployeeResponse response = new EmployeeResponse(
                7L, "Ana López", "Tech Lead", new BigDecimal("4500.00"), "Medellín", Instant.now(), Instant.now());
        when(employeeService.update(eq(7L), any(EmployeeRequest.class))).thenReturn(response);

        mockMvc.perform(put("/api/employees/{id}", 7L)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(7))
                .andExpect(jsonPath("$.nombre").value("Ana López"))
                .andExpect(jsonPath("$.cargo").value("Tech Lead"))
                .andExpect(jsonPath("$.ciudad").value("Medellín"));
    }

    @Test
    void putEmployee_conIdInexistente_devuelve404() throws Exception {
        EmployeeRequest request = new EmployeeRequest("Ana", "Backend", new BigDecimal("3500.00"), "Bogotá");
        when(employeeService.update(eq(999L), any(EmployeeRequest.class)))
                .thenThrow(new EmployeeNotFoundException(999L));

        mockMvc.perform(put("/api/employees/{id}", 999L)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.status").value(404))
                .andExpect(jsonPath("$.message").value("No se encontró el empleado con id 999"));
    }

    @Test
    void putEmployee_conPayloadInvalido_devuelve400() throws Exception {
        String invalidJson = """
                {"nombre":"","cargo":"QA","salario":1000.00,"ciudad":"Cali"}
                """;

        mockMvc.perform(put("/api/employees/{id}", 7L)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(invalidJson))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.fieldErrors[?(@.field=='nombre')]").exists());
    }
}
