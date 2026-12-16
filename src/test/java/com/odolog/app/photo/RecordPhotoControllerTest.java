package com.odolog.app.photo;

import com.odolog.app.common.auth.SessionConst;
import com.odolog.app.photo.domain.PhotoTarget;
import com.odolog.app.photo.dto.response.RecordPhotoResponse;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.hamcrest.Matchers.containsString;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(RecordPhotoController.class)
class RecordPhotoControllerTest {

    private static final byte[] JPEG = {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, (byte) 0xE0};

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private RecordPhotoService recordPhotoService;

    private MockHttpSession loginSessionOf(Long userId) {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, userId);
        return session;
    }

    @Test
    @DisplayName("JPEG 바이트를 그대로 받아 201 — 경로 조각이 기록 종류를 정한다")
    void attach() throws Exception {
        when(recordPhotoService.attach(eq(1L), eq("V10"), eq(PhotoTarget.FUEL), eq("R1"), any(byte[].class)))
                .thenReturn(new RecordPhotoResponse("P1", "R1"));

        mockMvc.perform(post("/api/vehicles/V10/fuel-records/R1/photos").session(loginSessionOf(1L))
                        .contentType(MediaType.IMAGE_JPEG).content(JPEG))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value("P1"))
                .andExpect(jsonPath("$.recordId").value("R1"));
        verify(recordPhotoService).attach(1L, "V10", PhotoTarget.FUEL, "R1", JPEG);
    }

    @Test
    @DisplayName("JPEG 가 아닌 형식으로 보내면 415, 모르는 기록 종류는 경로가 없다")
    void rejectsOtherTypes() throws Exception {
        mockMvc.perform(post("/api/vehicles/V10/expenses/R1/photos").session(loginSessionOf(1L))
                        .contentType(MediaType.IMAGE_PNG).content(new byte[]{1}))
                .andExpect(status().isUnsupportedMediaType());
        mockMvc.perform(post("/api/vehicles/V10/renewals/R1/photos").session(loginSessionOf(1L))
                        .contentType(MediaType.IMAGE_JPEG).content(JPEG))
                .andExpect(status().is4xxClientError());
        verifyNoInteractions(recordPhotoService);
    }

    @Test
    @DisplayName("로그인하지 않으면 401")
    void requiresLogin() throws Exception {
        mockMvc.perform(get("/api/vehicles/V10/photos"))
                .andExpect(status().isUnauthorized());
        verifyNoInteractions(recordPhotoService);
    }

    @Test
    @DisplayName("차량의 사진 목록")
    void list() throws Exception {
        when(recordPhotoService.findByVehicle(1L, "V10"))
                .thenReturn(List.of(new RecordPhotoResponse("P1", "R1"), new RecordPhotoResponse("P2", "R1")));

        mockMvc.perform(get("/api/vehicles/V10/photos").session(loginSessionOf(1L)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[1].id").value("P2"))
                .andExpect(jsonPath("$[1].recordId").value("R1"));
    }

    @Test
    @DisplayName("사진 내용은 JPEG, 공개 id 가 ETag 이고 같으면 304")
    void photoContent() throws Exception {
        when(recordPhotoService.findContent(1L, "V10", "P1")).thenReturn(JPEG);

        mockMvc.perform(get("/api/vehicles/V10/photos/P1").session(loginSessionOf(1L)))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.IMAGE_JPEG))
                .andExpect(content().bytes(JPEG))
                .andExpect(header().string(HttpHeaders.ETAG, "\"P1\""))
                .andExpect(header().string(HttpHeaders.CACHE_CONTROL, containsString("no-cache")))
                .andExpect(header().string(HttpHeaders.CACHE_CONTROL, containsString("private")));

        mockMvc.perform(get("/api/vehicles/V10/photos/P1").session(loginSessionOf(1L))
                        .header(HttpHeaders.IF_NONE_MATCH, "\"P1\""))
                .andExpect(status().isNotModified())
                .andExpect(content().bytes(new byte[0]));
    }

    @Test
    @DisplayName("삭제는 204")
    void deletePhoto() throws Exception {
        mockMvc.perform(delete("/api/vehicles/V10/photos/P1").session(loginSessionOf(1L)))
                .andExpect(status().isNoContent());
        verify(recordPhotoService).delete(1L, "V10", "P1");
    }
}
