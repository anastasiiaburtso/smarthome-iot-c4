workspace "SmartHome IoT MS" "Модель C4 системи управління розумним будинком з елементами IoT (ЛР № 8)" {

    !impliedRelationships false

    model {
        // Особи - основні актори ЛР № 6
        owner = person "Власник будинку" "Керує пристроями, сценаріями, режимом будинку й гостьовим доступом; отримує сповіщення"
        member = person "Член сім'ї" "Керує дозволеними пристроями; отримує сповіщення про критичні події"
        guest = person "Гість" "Тимчасово керує визначеними власником пристроями"
        support = person "Фахівець служби підтримки" "Аналізує журнал подій для діагностики несправностей"

        // Зовнішні системи - другорядні актори ЛР № 6 (ES-01...ES-03)
        iot = softwareSystem "Хмарна IoT-платформа виробників" "Виконує команди пристроїв, реєструє пристрої, передає стан пристроїв і сигнали датчиків, надає відеопотоки (ES-01)" "External"
        push = softwareSystem "Служба push-сповіщень" "Доставляє push-сповіщення на мобільні пристрої мешканців і повертає статус доставки (ES-02)" "External"
        security = softwareSystem "Система моніторингу охоронної компанії" "Приймає сигнал тривоги в режимі «Охорона» й підтверджує прийом (ES-03)" "External"

        shm = softwareSystem "SmartHome IoT MS" "Єдина точка керування IoT-пристроями будинку, сценарії автоматизації, гостьовий доступ, реагування на критичні події й журнал подій" {
            mobile = container "Мобільний застосунок" "Стан і керування пристроями, режим, сценарії, гостьовий доступ, журнал; приймає push-сповіщення" "TypeScript, React Native" "Mobile"
            console = container "Консоль служби підтримки" "Перегляд і фільтрація журналу подій будинків" "TypeScript, React (SPA)" "Browser"
            api = container "SmartHome API" "Логіка прецедентів: автентифікація, права доступу, керування пристроями, режими, сценарії, обробка сигналів датчиків, журнал" "TypeScript, Node.js, NestJS" {
                group "Шар представлення" {
                    authFilter = component "Фільтр автентифікації" "Перевіряє JWT-токен і роль у кожному запиті; вхід за email і паролем (UC-01, QR-03)" "NestJS Guard, Passport JWT"
                    deviceCtl = component "Контролер пристроїв" "Стан пристроїв, команди, відеопотік, підключення пристрою; надсилає оновлення стану (UC-02...UC-04, UC-07)" "NestJS controller, WebSocket gateway"
                    homeCtl = component "Контролер будинку" "Режим будинку, сценарії, гостьовий доступ (UC-06, UC-08, UC-09)" "NestJS controller"
                    logCtl = component "Контролер журналу" "Журнал подій та історія енергоспоживання (UC-12, UC-13)" "NestJS controller"
                }
                group "Шар застосунку й домену" {
                    accessSvc = component "Сервіс доступу" "Автентифікація, перевірка права керування пристроєм, гостьовий доступ (UC-01, UC-05, UC-09)" "TypeScript-модуль"
                    deviceMgr = component "Керування пристроями" "Сценарій виконання команди, оновлення стану, підключення пристрою (UC-02, UC-04, UC-07)" "TypeScript-модуль"
                    homeSvc = component "Сервіс будинку й сценаріїв" "Зміна режиму, перевірка й запуск сценаріїв за розкладом або подією (UC-06, UC-08)" "TypeScript-модуль, планувальник"
                    securityHandler = component "Обробник подій безпеки" "Класифікує сигнал датчика, звіряє з режимом, визначає адресатів (UC-10)" "TypeScript-модуль"
                    journalSvc = component "Сервіс журналу" "Реєструє команди й події, формує журнал і звіт енергоспоживання (UC-04, UC-12, UC-13)" "TypeScript-модуль"
                }
                group "Шар інфраструктури" {
                    repos = component "Репозиторії MySQL" "Реалізують ІРепозиторійПристроїв, ІРепозиторійЖурналу та репозиторії користувачів, будинків і сценаріїв (патерн Repository)" "TypeORM"
                    iotAdapter = component "Адаптер платформи IoT" "Реалізує ІПлатформаIoT: передає команди й реєстрацію; приймає сигнали датчиків (патерн Adapter)" "TypeScript, HTTP-клієнт, webhook"
                    pushAdapter = component "Адаптер сповіщень" "Реалізує ІСповіщення: публікує подію «критична подія» в брокер (патерн Adapter)" "TypeScript, amqplib"
                }
            }
            db = container "База даних smarthome_iot" "Таблиці ЛР № 4: user, owner, family_member, guest, home, device, device_permission, device_telemetry, scenario, scenario_action, event_log" "MySQL 8" "Database"
            broker = container "Брокер подій" "Черга «критичні події» з підтвердженням обробки й повторною доставкою" "RabbitMQ" "Queue"
            worker = container "Обробник сповіщень" "Надсилає push-сповіщення з одним повтором, передає тривогу охоронній компанії, записує інцидент" "TypeScript, Node.js (фоновий процес)"
        }

        // Рівень 1 - системний контекст (без технологій)
        owner -> shm "Керує пристроями, режимом, сценаріями й гостьовим доступом; переглядає журнал"
        member -> shm "Переглядає стан і керує дозволеними пристроями"
        guest -> shm "Керує дозволеними пристроями протягом періоду доступу"
        support -> shm "Переглядає журнал подій для діагностики"
        shm -> iot "Передає команди пристроям і реєструє нові пристрої"
        iot -> shm "Передає стан пристроїв і сигнали датчиків"
        shm -> push "Надсилає сповіщення про критичні події"
        push -> owner "Доставляє push-сповіщення"
        push -> member "Доставляє push-сповіщення"
        shm -> security "Передає сигнал тривоги в режимі «Охорона»"

        // Рівень 2 - контейнери
        owner -> mobile "Керує будинком і пристроями"
        member -> mobile "Керує дозволеними пристроями"
        guest -> mobile "Керує дозволеними пристроями"
        support -> console "Переглядає журнал подій" "HTTPS"
        mobile -> api "Викликає API з токеном доступу, отримує оновлення стану" "JSON/HTTPS, WSS"
        console -> api "Запитує журнал подій" "JSON/HTTPS"
        mobile -> iot "Відтворює відеопотік камери за посиланням від API" "HLS/HTTPS"
        api -> iot "Передає команди й реєструє пристрої" "JSON/HTTPS (REST)"
        iot -> api "Передає стан пристроїв і сигнали датчиків" "JSON/HTTPS (webhook)"
        api -> db "Читає й записує дані" "SQL/TCP, TLS"
        api -> broker "Публікує критичні події" "AMQP" "Async"
        worker -> broker "Отримує критичні події" "AMQP" "Async"
        worker -> push "Надсилає сповіщення й перевіряє статус доставки" "JSON/HTTPS"
        worker -> security "Передає сигнал тривоги" "JSON/HTTPS"
        worker -> db "Записує інцидент із результатом доставки" "SQL/TCP, TLS"
        push -> mobile "Доставляє push-сповіщення" "APNs / FCM"

        // Рівень 3 - компоненти SmartHome API
        mobile -> authFilter "Надсилає запити з токеном доступу" "JSON/HTTPS, WSS"
        console -> authFilter "Надсилає запити журналу" "JSON/HTTPS"
        authFilter -> accessSvc "Автентифікує користувача"
        authFilter -> deviceCtl "Передає запит"
        authFilter -> homeCtl "Передає запит"
        authFilter -> logCtl "Передає запит"
        deviceCtl -> deviceMgr "Викликає сценарій прецедента"
        homeCtl -> homeSvc "Змінює режим, зберігає сценарій"
        homeCtl -> accessSvc "Надає гостьовий доступ"
        logCtl -> journalSvc "Запитує журнал і звіт"
        deviceMgr -> accessSvc "Перевіряє право керування (UC-05)"
        deviceMgr -> repos "Читає й зберігає пристрої та показання"
        deviceMgr -> iotAdapter "Передає команду пристрою"
        deviceMgr -> journalSvc "Реєструє команду" "" "Async"
        homeSvc -> deviceMgr "Виконує дії сценарію"
        homeSvc -> repos "Зберігає режим і сценарії"
        accessSvc -> repos "Читає облікові записи й дозволи"
        securityHandler -> repos "Читає пристрій і будинок, зберігає стан"
        securityHandler -> homeSvc "Передає подію-тригер сценарію"
        securityHandler -> pushAdapter "Передає подію для сповіщення"
        journalSvc -> repos "Зберігає й читає записи журналу"
        iotAdapter -> securityHandler "Передає сигнал датчика" "" "Async"
        iotAdapter -> iot "Передає команди й реєстрацію" "JSON/HTTPS (REST)"
        iot -> iotAdapter "Передає стан і сигнали датчиків" "JSON/HTTPS (webhook)"
        repos -> db "Читає й записує дані" "SQL/TCP, TLS"
        pushAdapter -> broker "Публікує подію" "AMQP" "Async"

        // Розгортання
        prod = deploymentEnvironment "Production" {
            deploymentNode "Смартфон мешканця" "" "iOS або Android" {
                mobileInst = containerInstance mobile
            }
            deploymentNode "ПК фахівця підтримки" "" "Веб-браузер" {
                consoleInst = containerInstance console
            }
            deploymentNode "Amazon Web Services" "" "Регіон eu-central-1 (Франкфурт)" {
                deploymentNode "Сервер застосунків" "" "Amazon EC2, Ubuntu Server 24.04 LTS, Docker Engine" {
                    proxy = infrastructureNode "Зворотний проксі" "Завершує TLS 1.2+, роздає статичні файли консолі, маршрутизує /api, /ws і webhook" "nginx"
                    apiInst = containerInstance api
                    brokerInst = containerInstance broker
                    workerInst = containerInstance worker
                }
                deploymentNode "Керована СКБД" "" "Amazon RDS for MySQL 8.0, Multi-AZ" {
                    dbInst = containerInstance db
                }
            }
        }
        mobileInst -> proxy "Надсилає запити до API й підтримує WebSocket-з'єднання" "HTTPS/WSS, порт 443"
        consoleInst -> proxy "Завантажує консоль і надсилає запити" "HTTPS, порт 443"
        proxy -> apiInst "Передає запити до API" "HTTP, порт 3000"
    }

    views {
        systemContext shm "Context" "Діаграма системного контексту SmartHome IoT MS" {
            include *
            autoLayout lr
        }

        container shm "Containers" "Діаграма контейнерів SmartHome IoT MS" {
            include *
            // зв'язки показано на діаграмі контексту
            exclude relationship==push->owner
            exclude relationship==push->member
            autoLayout lr 250 150
        }

        component api "Components" "Діаграма компонентів контейнера SmartHome API" {
            include *
            // зв'язок показано на діаграмі контейнерів
            exclude relationship==mobile->iot
            autoLayout lr 200 120
        }

        dynamic shm "UC10" "Динамічна діаграма UC-10 «Отримати сповіщення про критичну подію»" {
            iot -> api "Передає сигнал спрацювання датчика"
            api -> db "Читає пристрій за зовнішнім ідентифікатором, режим будинку й адресатів"
            api -> broker "Публікує подію «критична подія» з адресатами"
            worker -> broker "Отримує подію"
            worker -> push "Надсилає push-сповіщення й перевіряє статус доставки (до двох спроб)"
            push -> mobile "Доставляє push-сповіщення мешканцю"
            worker -> security "Передає сигнал тривоги (режим «Охорона», охоронний датчик)"
            worker -> db "Записує інцидент зі статусами доставки й тривоги"
            autoLayout lr
        }

        deployment shm prod "Deployment" "Діаграма розгортання, середовище Production" {
            include *
            // запити від клієнтів проходять через зворотний проксі
            exclude relationship==mobileInst->apiInst
            exclude relationship==consoleInst->apiInst
            autoLayout lr
        }

        styles {
            element "Element" {
                color #ffffff
            }
            element "Person" {
                shape Person
                background #08427b
            }
            element "Software System" {
                background #438dd5
            }
            element "External" {
                background #8b8b8b
            }
            element "Container" {
                background #438dd5
            }
            element "Mobile" {
                shape MobileDevicePortrait
            }
            element "Browser" {
                shape WebBrowser
            }
            element "Database" {
                shape Cylinder
            }
            element "Queue" {
                shape Pipe
            }
            element "Component" {
                background #b7d6f4
                color #000000
            }
            element "Deployment Node" {
                color #000000
            }
            element "Infrastructure Node" {
                background #e5e5e5
                color #000000
            }
            relationship "Relationship" {
                style dashed
            }
            relationship "Async" {
                style dotted
            }
        }
    }

}
