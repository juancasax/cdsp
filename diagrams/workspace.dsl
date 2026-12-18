workspace "COVESA Central Data Service Playground (CDSP)" "C4 model diagrams for the COVESA Central Data Service Playground (CDSP) architecture" {

    !identifiers hierarchical

    model {
        knowledgeEngineer = person "Knowledge Engineer & Domain expert" "Provider of domain expertise"

        onboardOffboardApplications = softwareSystem "Onboard and Offboard applications" "Contributing and consuming information and knowledge" {
            tags "External Software System"
        }

        remotiveLabsPlatform = softwareSystem "RemotiveLabs Virtual Signal Platform" "Virtual signal platform in the cloud" {
            tags "External Software System"
        }

        s2dm = softwareSystem "S2DM" "COVESA tool that generates data schemas from a GraphQL model." {
            tags "External Software System"
        }

        aiAgents = softwareSystem "AI Agents" "E.g. LLM based agent, graph retrieval via MCP" {
            tags "External Software System"
        }

        cdsp = softwareSystem "Central Data Service Playground (CDSP)" "Central data service playground providing information, knowledge, graph retrieval and supporting data services." {

            informationLayerServer = container "Information Layer Server" "Provides access to information-layer data and abstracts the underlying time-series data store." "Node.js" {
                dbRouter = component "DB Router" "Receives client requests (get, set, subscribe, unsubscribe) and passes them to the data store handler." "Node.js, JSON-RPC 2.0 over WebSocket"
                iotdbHandler = component "IoTDB Handler" "Reads and writes data points in IoTDB, serves subscriptions by polling and checks data points against the data point schema." "Node.js, IoTDB client"

                dbRouter -> iotdbHandler "Passes get, set, subscribe and unsubscribe requests to" "in-process"
            }

            timeseriesDataServer = container "Timeseries Data Server" "Serves timeseries data in VSS and other data models." "Apache IoTDB" {
                tags "Database"
            }

            group "Knowledge Layer" {
                knowledgeLayerServer = container "Knowledge Layer Server" "Connects to the Information Layer, turns its data into RDF, runs the reasoning queries and holds the inference engine adapters." "C++" {
                    connector = component "Information Layer Connector" "Subscribes to the data points of the use case in the Information Layer and sends the results back. Keeps a registry of open requests." "C++, WebSocket client"
                    modelConfiguration = component "Model Configuration" "Reads the environment and model_config.json with the use case files: ontologies, rules, SHACL shapes and queries." "C++, JSON"
                    tripleAssembler = component "Triple Assembler" "Turns each data message into RDF observations." "C++"
                    reasoningQueryService = component "Reasoning Query Service" "Runs the output queries and turns the results into JSON." "C++"
                    reasonerAdaptor = component "Reasoner Adapters" "One adapter per inference engine (CQELS, RDFox, RDF4J) behind a common interface, chosen by inference_engine in model_config.json." "C++"

                    connector -> tripleAssembler "Passes data messages to" "in-process"
                    connector -> reasoningQueryService "Gets results from" "in-process"
                    tripleAssembler -> reasonerAdaptor "Loads observations using" "in-process"
                    reasoningQueryService -> reasonerAdaptor "Runs output queries using" "in-process"
                    reasonerAdaptor -> modelConfiguration "Loads ontologies and rules from" "in-process"
                }

                inferenceEngineService = container "Inference Engine Service" "Stores RDF data and evaluates rules and queries. One engine runs, chosen by the Compose profile." "CQELS (default), RDFox or RDF4J"

                knowledgeLayerServer -> inferenceEngineService "Loads data and runs queries using" "HTTP REST"
                knowledgeLayerServer.reasonerAdaptor -> inferenceEngineService "Sends data, rules and queries to" "HTTP REST"
            }

            vectorStorageServer = container "Vector Storage Server" "Stores ontology node embeddings." "e.g. Chroma" {
                tags "Database" "WIP"
            }

            graphRetrievalMcpServer = container "Graph Retrieval MCP Server" "Provides graph retrieval strategies to AI agents through MCP." "TypeScript" {
                tags "WIP"

                mcpTransport = component "MCP Transport" "Exposes all strategies as MCP tools. Handles session and auth." "MCP Streamable HTTP"
                strategyLayer = component "Strategy Layer" "seed_expand, local_fanout, path_find, timeseries_aware + extensible" "TypeScript"
                sharedServices = component "Shared Services" "Semantic Search, Graph Traversal, Live Data, Temporal Analysis" "TypeScript"
                knowledgeGraphAdapter = component "Knowledge Graph Adapter" "query (sparql), traverse (seeds), pathFind(from, to), describe(iri)" "Interface"
                vectorStoreAdapter = component "Vector Store Adapter" "search(query, n), filter(query, metadata)" "Interface"
                informationLayerAdapter = component "Information Layer Adapter" "get(path, instance), subscribe(path), timeseries(path, range)" "Interface"

                mcpTransport -> strategyLayer "Dispatches to selected strategy" "in-process"
                strategyLayer -> sharedServices "Delegates retrieval operations" "in-process"
                sharedServices -> vectorStoreAdapter "Semantic node search" "in-process"
                sharedServices -> knowledgeGraphAdapter "Graph queries and traversal" "in-process"
                sharedServices -> informationLayerAdapter "Live data and timeseries" "in-process"
            }

            remotiveLabsBridge = container "RemotiveLabs Bridge" "Streams subscribed signals from the RemotiveLabs virtual signal platform to the Information Layer. It can also write them to IoTDB directly." "Python" {
                -> remotiveLabsPlatform "Subscribes to signals from" "Remotive API"
            }

            vissServer = container "VISS Server" "Serves VSS data via the VISS API." "VISSR" {
                -> cdsp.timeseriesDataServer "Sends VSS get/set requests to" "IoTDB API/SQL"
            }

            // Container relationships. They come before the component relationships, so that no implied relationships with component labels are created.
            onboardOffboardApplications -> informationLayerServer "Read and write vehicle data and reasoning results using" "JSON-RPC 2.0 over WebSocket"
            knowledgeLayerServer -> informationLayerServer "Subscribes to vehicle data from and writes results to" "JSON-RPC 2.0 over WebSocket"
            remotiveLabsBridge -> informationLayerServer "Writes current values to" "JSON-RPC 2.0 over WebSocket"
            s2dm -> informationLayerServer "Generates the data point schema for" "files"
            s2dm -> knowledgeLayerServer "Generates the SHACL shapes for" "files"
            knowledgeEngineer -> s2dm "Defines the data model using"
            knowledgeEngineer -> knowledgeLayerServer "Writes the use case files for" "files"
            informationLayerServer -> timeseriesDataServer "Reads, writes and polls data points in" "IoTDB Node.js client"

            // Information Layer external relationships
            onboardOffboardApplications -> cdsp.informationLayerServer.dbRouter "Read and write vehicle data and reasoning results using" "JSON-RPC 2.0 over WebSocket"
            informationLayerServer.iotdbHandler -> timeseriesDataServer "Reads, writes and polls data points in" "IoTDB Node.js client"
            cdsp.remotiveLabsBridge -> cdsp.informationLayerServer.dbRouter "Writes current values to" "JSON-RPC 2.0 over WebSocket"
            s2dm -> cdsp.informationLayerServer.iotdbHandler "Generates the data point schema for" "files"

            // Knowledge Layer external relationships
            knowledgeLayerServer.connector -> cdsp.informationLayerServer.dbRouter "Subscribes to vehicle data from and writes results to" "JSON-RPC 2.0 over WebSocket"
            s2dm -> cdsp.knowledgeLayerServer.modelConfiguration "Generates the SHACL shapes for" "files"
            knowledgeEngineer -> cdsp.knowledgeLayerServer.modelConfiguration "Writes the use case files for" "files"

            // Graph RAG Server external relationships
            aiAgents -> graphRetrievalMcpServer.mcpTransport "Invokes Graph Retrieval Tool" "MCP Streamable HTTP"
            graphRetrievalMcpServer.informationLayerAdapter -> cdsp.informationLayerServer.dbRouter "Live and historical data" "JSON-RPC 2.0 over WebSocket"
            graphRetrievalMcpServer.knowledgeGraphAdapter -> cdsp.knowledgeLayerServer "SPARQL queries" "HTTP SPARQL"
            vectorStorageServer -> graphRetrievalMcpServer.vectorStoreAdapter "Embedding search" "HTTP REST"
        }

        cdspUser = person "CDSP user" "Developer or user of use-cases" {
            -> cdsp "Creates or operates use-cases using"
        }

        southboundDataSources = softwareSystem "Southbound Data Sources" "E.g. real and virtual data feeders, simulators, gateways, ECUs." {
            tags "External Software System"

            -> cdsp "Sends timeseries data (VSS + other data models) to" "IoTDB API/SQL"
            cdsp -> southboundDataSources "Subscribes to data from"
        }

        bigDataCloud = softwareSystem "Big data" "Big data systems in the cloud" {
            tags "External Software System"

            -> cdsp "Co-operates with" "data-centric"
        }

        largeECUs = softwareSystem "Large ECUs" "e.g. HPC, zone and domain controllers" {
            tags "External Software System"

            -> cdsp "Co-operates with" "data-centric"
        }

        useCaseClients = softwareSystem "Use-case Clients" "Clients defining and manipulating data, e.g. functions and tooling, for use-cases" {
            tags "External Software System"

            -> cdsp "Makes data requests to" "e.g. VISS API, Native API, DB query language"
        }

        dbClients = softwareSystem "DB Clients" "Clients defining and manipulating data, in the VSS data model and other data models, using the database" {
            tags "External Software System"

            -> cdsp.timeseriesDataServer "Sends Data Definition and Data Manipulation requests to" "IoTDB API/SQL"
        }

        vissClients = softwareSystem "VISS Clients" "Clients manipulating VSS data using the VISS API." {
            tags "External Software System"

            -> cdsp.vissServer "Makes VISS get/set/sub requests for VSS data from" "VISS API"
        }
    }

    views {
        systemContext cdsp "CDSP-SystemContext" {
            include *
            exclude knowledgeEngineer remotiveLabsPlatform dbClients vissClients onboardOffboardApplications aiAgents
            autolayout tb
            description "Who uses CDSP and which external systems send data to it, read data from it or work with it."
        }

        container cdsp "CDSP-Containers" {
            include *
            autolayout lr
            description "The servers, data stores and bridges inside CDSP, and how users and external systems connect to them."
        }

        component cdsp.informationLayerServer "IL-Components" {
            description "How the Information Layer Server takes client requests over WebSocket and reads and writes the timeseries data store."
            include *
            autolayout lr
        }

        component cdsp.knowledgeLayerServer "KL-Components" {
            description "How the Knowledge Layer Server gets data from the Information Layer, converts it to RDF, runs the reasoner and returns the results."

            include *
            autolayout lr
        }

        component cdsp.graphRetrievalMcpServer "Graph-RAG-Components" {
            description "How the planned Graph Retrieval MCP Server gives AI agents graph retrieval tools over the knowledge graph, the vector store and the Information Layer."

            include *
            autolayout lr
        }

        styles {
            element "Person" {
                shape person
                background #08427b
                color #ffffff
            }
            element "Software System" {
                background #1168bd
                color #ffffff
            }
            element "External Software System" {
                background #8c8496
                color #ffffff
            }
            element "Container" {
                background #23a2d9
                color #ffffff
            }
            element "Component" {
                background #c2c9eb
                color #222222
                stroke #000000
            }
            element "Database" {
                shape cylinder
            }
            element "WIP" {
                border dashed
                opacity 60
            }
            relationship "Reconstructed" {
                dashed true
                color #b36b00
            }
        }

    }

    configuration {
        scope softwaresystem
    }
}
