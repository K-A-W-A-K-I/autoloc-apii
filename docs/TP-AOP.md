# TP AOP – Journalisation des services AutoLoc

L’aspect applique une journalisation commune aux méthodes publiques des beans `@Service` du package `tn.esprit.autoloc.autolocapi.service`. Le pointcut `serviceMethods()` reprend le périmètre de la couche métier définie dans l’Atelier 4. Spring exécute les advices lorsque l’appel passe par le proxy du service. Un appel interne via `this` contourne ce proxy. [Référence Spring sur les proxies AOP](https://docs.spring.io/spring-framework/reference/core/aop/proxying.html)

## Advices appliqués

| Advice | Moment d’exécution | Trace produite |
| --- | --- | --- |
| `@Before` | Avant l’appel | Signature de la méthode appelée |
| `@AfterReturning` | Quand la méthode se termine normalement | Retour normal |
| `@AfterThrowing` | Quand l’appel se termine par une exception | Type de l’exception levée |
| `@After` | À la sortie, avec ou sans exception | Fin de l’appel |
| `@Around` | Autour de l’appel | Durée écoulée en millisecondes, y compris en cas d’exception |

`@Around` appelle `proceed()` une fois et transmet le résultat ou l’exception d’origine. Les traces contiennent les signatures de méthode et le type d’exception. [Référence Spring sur les advices](https://docs.spring.io/spring-framework/reference/core/aop/ataspectj/advice.html)

## Captures des logs

Les captures montrent les extraits du fichier de logs Spring Boot ouverts dans le Bloc-notes. La première ligne indique la requête exécutée et le statut HTTP observé.

`GET /api/agences` renvoie **HTTP 200**. La méthode `AgenceServiceImpl.findAll()` déclenche `@AfterReturning` lors du retour normal.

![Capture des logs du retour normal](aop/logs-succes.png)

`GET /api/agences/999999` renvoie **HTTP 404**. `AgenceServiceImpl.findById(..)` lève `ResourceNotFoundException`, ce qui déclenche `@AfterThrowing`. Les traces `@After` et `@Around` apparaissent aussi.

![Capture des logs lorsque l’agence est introuvable](aop/logs-exception.png)

Les requêtes ont été exécutées sur l’API démarrée avec une base MySQL de démonstration. `GET /api/vehicules` et `GET /api/agences/chiffre-affaires` ont également renvoyé **HTTP 200** et produit les traces attendues. La seconde route vérifie une méthode annotée `@Transactional`.

## Reproduire les captures

Démarrer l’API comme indiqué dans le [README](../README.md), puis exécuter ces requêtes dans PowerShell et observer les logs de l’application. Remplacer `999999` si cet identifiant existe dans la base utilisée.

```powershell
curl.exe -i http://localhost:8081/api/agences
curl.exe -i http://localhost:8081/api/agences/999999
```

## Code source joint

- [AopConfig.java](../autoloc-api/src/main/java/tn/esprit/autoloc/autolocapi/config/AopConfig.java) active les proxies AOP et enregistre l’aspect comme bean Spring.
- [ServiceLoggingAspect.java](../autoloc-api/src/main/java/tn/esprit/autoloc/autolocapi/aspect/ServiceLoggingAspect.java) définit le pointcut et les cinq advices.
- [pom.xml](../autoloc-api/pom.xml) déclare la dépendance AspectJ `aspectjweaver`.
