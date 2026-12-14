package tn.esprit.autoloc.autolocapi.aspect;

import java.util.concurrent.TimeUnit;

import org.aspectj.lang.JoinPoint;
import org.aspectj.lang.ProceedingJoinPoint;
import org.aspectj.lang.annotation.After;
import org.aspectj.lang.annotation.AfterReturning;
import org.aspectj.lang.annotation.AfterThrowing;
import org.aspectj.lang.annotation.Around;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Before;
import org.aspectj.lang.annotation.Pointcut;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.core.annotation.Order;

@Aspect
@Order(0)
public class ServiceLoggingAspect {

    private static final Logger log = LoggerFactory.getLogger(ServiceLoggingAspect.class);

    @Pointcut("execution(public * tn.esprit.autoloc.autolocapi.service..*.*(..))"
            + " && @within(org.springframework.stereotype.Service)")
    public void serviceMethods() {
    }

    @Before("serviceMethods()")
    public void logEntry(JoinPoint joinPoint) {
        log.info("[@Before] Entrée dans {}", joinPoint.getSignature().toShortString());
    }

    @AfterReturning("serviceMethods()")
    public void logSuccess(JoinPoint joinPoint) {
        log.info("[@AfterReturning] Retour normal de {}", joinPoint.getSignature().toShortString());
    }

    @AfterThrowing(pointcut = "serviceMethods()", throwing = "exception", argNames = "joinPoint,exception")
    public void logFailure(JoinPoint joinPoint, Throwable exception) {
        log.warn("[@AfterThrowing] {} a levé {}", joinPoint.getSignature().toShortString(),
                exception.getClass().getSimpleName());
    }

    @After("serviceMethods()")
    public void logExit(JoinPoint joinPoint) {
        log.info("[@After] Sortie de {}", joinPoint.getSignature().toShortString());
    }

    @Around("serviceMethods()")
    public Object logDuration(ProceedingJoinPoint joinPoint) throws Throwable {
        long start = System.nanoTime();
        try {
            return joinPoint.proceed();
        } finally {
            long durationMs = TimeUnit.NANOSECONDS.toMillis(System.nanoTime() - start);
            log.info("[@Around] Durée de {} = {} ms", joinPoint.getSignature().toShortString(), durationMs);
        }
    }
}
