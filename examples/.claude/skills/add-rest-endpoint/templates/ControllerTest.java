// Shape to follow for new controller tests. Adapt package, names and fixtures to the feature.
// Written for Spring Boot 3.4+ (@MockitoBean). On Spring Boot 4, @WebMvcTest moved to
// org.springframework.boot.webmvc.test.autoconfigure. On Boot < 3.4 use @MockBean.
package com.example.orders.api;

import static org.mockito.BDDMockito.given;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(OrderController.class)
class OrderControllerTest {

    @Autowired MockMvc mvc;
    @MockitoBean OrderService orderService;

    @Test
    void getOrder_existingId_returns200WithBody() throws Exception {
        given(orderService.getOrder(42L)).willReturn(OrderFixtures.orderDto(42L));

        mvc.perform(get("/api/orders/{id}", 42L))
           .andExpect(status().isOk())
           .andExpect(jsonPath("$.id").value(42));
    }

    @Test
    void getOrder_unknownId_returns404ProblemDetail() throws Exception {
        given(orderService.getOrder(99L)).willThrow(new NotFoundException("Order 99 not found"));

        mvc.perform(get("/api/orders/{id}", 99L))
           .andExpect(status().isNotFound())
           .andExpect(jsonPath("$.title").exists());
    }

    @Test
    void searchOrders_invalidPageSize_returns400() throws Exception {
        mvc.perform(get("/api/orders").param("size", "1000"))
           .andExpect(status().isBadRequest());
    }
}
