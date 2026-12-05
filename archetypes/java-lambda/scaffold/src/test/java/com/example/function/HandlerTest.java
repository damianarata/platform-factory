package com.example.function;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.Map;
import org.junit.jupiter.api.Test;

class HandlerTest {

    @Test
    void returnsOk() {
        Map<String, Object> response = new Handler().handleRequest(Map.of("id", "1"), null);
        assertEquals(200, response.get("statusCode"));
        assertEquals(1, response.get("received"));
    }
}
