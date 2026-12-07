package br.com.gerenciadorfinanceiro.config.idempotency;

import br.com.gerenciadorfinanceiro.model.Usuario;
import br.com.gerenciadorfinanceiro.service.IdempotencyService;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.core.annotation.Order;
import org.springframework.http.MediaType;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.util.ContentCachingResponseWrapper;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.Map;

@Component
@Order(10)
@RequiredArgsConstructor
public class IdempotencyFilter extends OncePerRequestFilter {

    public static final String IDEMPOTENCY_HEADER = "Idempotency-Key";
    public static final String REPLAYED_HEADER = "Idempotent-Replayed";

    private final IdempotencyService idempotencyService;
    private final ObjectMapper objectMapper;

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain filterChain)
            throws ServletException, IOException {

        String idempotencyKey = request.getHeader(IDEMPOTENCY_HEADER);
        if (idempotencyKey == null || idempotencyKey.isBlank()) {
            idempotencyKey = request.getHeader(IDEMPOTENCY_HEADER.toLowerCase());
        }

        // Se o header não foi enviado ou a requisição for de leitura, segue fluxo padrão sem idempotência
        if (idempotencyKey == null || idempotencyKey.isBlank() || isMetodoLeitura(request.getMethod())) {
            filterChain.doFilter(request, response);
            return;
        }

        CachedBodyHttpServletRequest cachedRequest;
        try {
            cachedRequest = new CachedBodyHttpServletRequest(request);
        } catch (IllegalArgumentException ex) {
            enviarRespostaErro(response, HttpServletResponse.SC_REQUEST_ENTITY_TOO_LARGE, "Payload Too Large", ex.getMessage(), request.getRequestURI());
            return;
        }
        ContentCachingResponseWrapper responseWrapper = new ContentCachingResponseWrapper(response);

        Long usuarioId = extrairUsuarioId();
        String requestHash = idempotencyService.calcularHash(cachedRequest.getBodyAsString());

        IdempotencyCheckResult checkResult;
        try {
            checkResult = idempotencyService.verificarOuIniciar(
                    idempotencyKey,
                    usuarioId,
                    cachedRequest.getMethod(),
                    cachedRequest.getRequestURI(),
                    requestHash
            );
        } catch (IllegalArgumentException ex) {
            enviarRespostaErro(response, HttpServletResponse.SC_BAD_REQUEST, "Bad Request", ex.getMessage(), request.getRequestURI());
            return;
        }

        if (checkResult.payloadDivergente()) {
            enviarRespostaErro(response, 422, "Unprocessable Entity",
                    "Idempotency-Key já utilizada para uma requisição com corpo/parâmetros diferentes.", request.getRequestURI());
            return;
        }

        if (checkResult.emProcessamento()) {
            enviarRespostaErro(response, HttpServletResponse.SC_CONFLICT, "Conflict",
                    "Operação em processamento para esta Idempotency-Key. Aguarde a finalização.", request.getRequestURI());
            return;
        }

        if (checkResult.responseStatusCode() != null) {
            // Replay da resposta em cache gravada originalmente!
            response.setStatus(checkResult.responseStatusCode());
            response.setHeader(REPLAYED_HEADER, "true");
            response.setContentType(MediaType.APPLICATION_JSON_VALUE + ";charset=UTF-8");
            response.setCharacterEncoding(StandardCharsets.UTF_8.name());
            if (checkResult.responseBody() != null) {
                byte[] bytes = checkResult.responseBody().getBytes(StandardCharsets.UTF_8);
                response.getOutputStream().write(bytes);
                response.getOutputStream().flush();
            }
            return;
        }

        // Nova requisição: executa os controllers normalmente
        try {
            filterChain.doFilter(cachedRequest, responseWrapper);

            int status = responseWrapper.getStatus();
            byte[] responseBytes = responseWrapper.getContentAsByteArray();
            String responseBody = new String(responseBytes, StandardCharsets.UTF_8);

            if (status < 500) {
                idempotencyService.registrarConclusao(idempotencyKey, usuarioId, status, responseBody);
            } else {
                idempotencyService.registrarFalha(idempotencyKey, usuarioId, status, responseBody);
            }

            responseWrapper.copyBodyToResponse();
        } catch (Exception ex) {
            idempotencyService.registrarFalha(idempotencyKey, usuarioId, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, ex.getMessage());
            throw ex;
        }
    }

    private boolean isMetodoLeitura(String method) {
        return "GET".equalsIgnoreCase(method) || "OPTIONS".equalsIgnoreCase(method) || "HEAD".equalsIgnoreCase(method);
    }

    private Long extrairUsuarioId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth != null && auth.getPrincipal() instanceof Usuario usuario) {
            return usuario.getId();
        }
        return 0L;
    }

    private void enviarRespostaErro(HttpServletResponse response, int status, String error, String message, String path) throws IOException {
        response.setStatus(status);
        response.setContentType(MediaType.APPLICATION_JSON_VALUE + ";charset=UTF-8");
        response.setCharacterEncoding(StandardCharsets.UTF_8.name());
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("timestamp", Instant.now().toString());
        body.put("status", status);
        body.put("error", error);
        body.put("message", message);
        body.put("path", path);
        byte[] jsonBytes = objectMapper.writeValueAsBytes(body);
        response.getOutputStream().write(jsonBytes);
        response.getOutputStream().flush();
    }
}
