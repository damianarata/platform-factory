package com.example.library;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class SlugsTest {

    @Test
    void buildsSlug() {
        assertEquals("hello-world", Slugs.of("  Hello, World! "));
    }
}
