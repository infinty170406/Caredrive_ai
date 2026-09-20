package com.caredrive.monolith.api;

import com.caredrive.monolith.service.AudioTranscriptionService;
import com.caredrive.monolith.service.TranscriptionResult;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(AiController.class)
class AiControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockBean
    private AudioTranscriptionService audioTranscriptionService;

    @Test
    void shouldAcceptMultipartAudioAndReturnTranscript() throws Exception {
        when(audioTranscriptionService.transcribe(any()))
            .thenReturn(new TranscriptionResult("Bonjour", 0.97, true, "whisper", "fr", 1200));

        final MockMultipartFile audio = new MockMultipartFile(
            "file",
            "voice.wav",
            "audio/wav",
            "fake-audio-bytes".getBytes()
        );

        mockMvc.perform(multipart("/api/v1/ai/transcribe").file(audio))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.transcript").value("Bonjour"))
            .andExpect(jsonPath("$.success").value(true));
    }
}
