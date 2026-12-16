package com.odolog.app.maintenance;

import com.odolog.app.common.auth.SessionConst;
import com.odolog.app.maintenance.domain.CustomServiceType;
import com.odolog.app.maintenance.dto.request.CustomServiceTypeRequest;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(CustomServiceTypeController.class)
class CustomServiceTypeControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private CustomServiceTypeService customServiceTypeService;

    private MockHttpSession loginSessionOf(Long userId) {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, userId);
        return session;
    }

    @Test
    @DisplayName("목록은 공개 id·이름·주기만 싣는다")
    void list() throws Exception {
        when(customServiceTypeService.findMine(1L))
                .thenReturn(List.of(new CustomServiceType(null, "블랙박스 점검", null, 12)));

        mockMvc.perform(get("/api/service-types").session(loginSessionOf(1L)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").isString())
                .andExpect(jsonPath("$[0].name").value("블랙박스 점검"))
                .andExpect(jsonPath("$[0].intervalMonths").value(12))
                .andExpect(jsonPath("$[0].owner").doesNotExist());
    }

    @Test
    @DisplayName("등록은 201, 이름이 비거나 두 줄이면 400")
    void create() throws Exception {
        when(customServiceTypeService.create(eq(1L), any(CustomServiceTypeRequest.class)))
                .thenReturn(new CustomServiceType(null, "구동 벨트", 40000, null));

        mockMvc.perform(post("/api/service-types").session(loginSessionOf(1L))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"구동 벨트\",\"intervalKm\":40000}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.intervalKm").value(40000));

        mockMvc.perform(post("/api/service-types").session(loginSessionOf(1L))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"한 줄\\n두 줄\",\"intervalKm\":40000}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.field").value("name"));
    }

    @Test
    @DisplayName("삭제는 204, 로그인하지 않으면 401")
    void deleteType() throws Exception {
        mockMvc.perform(delete("/api/service-types/TYPE00000001").session(loginSessionOf(1L)))
                .andExpect(status().isNoContent());
        verify(customServiceTypeService).delete(1L, "TYPE00000001");

        mockMvc.perform(get("/api/service-types")).andExpect(status().isUnauthorized());
    }
}
