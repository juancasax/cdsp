---
title: "Software Architecture"
linkTitle: "Software architecture model"
---

{{< cards >}}
  {{< card link="#introduction" title="Learn" icon="document-text" subtitle="A quick introduction to how the project models the software architecture" >}}
  {{< card link="/cdsp/architecture/" title="Explore further" icon="document-text" subtitle="Explore an interactive C4 Model of the CDSP software architecture" >}}
{{< /cards >}}

## Introduction
### Visualisation model
CDSP uses the [C4 model](https://c4model.com/) for visualising the software architecture. C4 was adopted as it is easy to learn, developer friendly and is intended to be readable by the widest possible audience.

If you are not familiar with the C4 model 5-10 minutes spent reading the landing page of the [C4 website](https://c4model.com/) will quickly get you up to speed on what you need to know.

Briefly, C4 is an abstraction-first approach to diagramming architectures. A hierarchy of abstractions are used to describe the static structure of a system: *software systems*, *containers*, *components*, and *code*. Each of which can be visualised with a hierarchy of corresponding diagrams: *system context*, *containers*, *components*, and *code*.

![Hierarchy of C4 Model static diagrams](https://c4model.com/images/c4-static.png "Hierarchy of C4 Model static diagrams (C4 website)")

Note: The C4 Model predates Docker and defines a different meaning to the term *container*. In C4 a container represents an application or data store.

#### Representation
The CDSP C4 model is maintained as an architecture-as-code textual model using Structurizr DSL. An interactive graphical representation of the model is integrated into this documentation site as a web minisite which can be found [here](/cdsp/architecture/). A modal dialog introducing the site navigation is displayed when the site is first entered or with the keyboard shortcut `?`


Automation note: The graphical minisite is automatically generated from the textual model using the Structurizr tooling when ever the model changes.

## How the model is written
The model in [`diagrams/workspace.dsl`](https://github.com/COVESA/cdsp/blob/main/diagrams/workspace.dsl) follows these rules, so that all views read the same way. Please keep to them when you change the model.

- **Element names:** no "CDSP" prefix for elements inside the CDSP boundary, for example "Information Layer Server", not "CDSP Information Layer Server".
- **Descriptions:** one sentence on what the element does.
- **Technology:** every container and component has one. Use the same strings everywhere:

  | Where | Technology string |
  | --- | --- |
  | Information Layer API | `JSON-RPC 2.0 over WebSocket` |
  | REST interfaces | `HTTP REST` |
  | Access to Apache IoTDB from the Information Layer | `IoTDB Node.js client` |
  | MCP interface | `MCP Streamable HTTP` |
  | Calls inside one container | `in-process` |
  | Configuration read from disk | `files` |

- **Relationship labels:** a verb, with the preposition at the end, for example "Reads data from" or "Writes results to". Each relationship has a technology.
- **Relationships per level:** where components of two containers talk to each other, also add an explicit relationship between the two containers, with a label for that level. Otherwise Structurizr copies the component relationship, with its component label, up to the container and system context views (implied relationships).
- **Tags and styles:**

  | Tag | Meaning | Style |
  | --- | --- | --- |
  | `External Software System` | Outside CDSP | Grey |
  | `Database` | Data store | Cylinder |
  | `WIP` | Work in progress: planned, not built yet | Dashed border, faded |

- **View descriptions:** say what the reader learns from the view, not only which element it shows.
- **View keys:** do not change them. Links to the interactive model use them.

## How to update and preview the model
The commands below use the [Structurizr](https://docs.structurizr.com/) tooling image, the same as the GitHub workflow that builds this site. The current list of releases is at [docs.structurizr.com/binaries](https://docs.structurizr.com/binaries). Run them from the repository root, unless stated otherwise.

Validate the model:
```shell
docker run --rm -u `id -u` -v "$PWD/diagrams:/workspace" -w /workspace \
  structurizr/structurizr:2026.10.26-noble validate -workspace workspace.dsl
```

Export the static website into the documentation site:
```shell
mkdir -p docs/doc-site/static/architecture
docker run --rm -u `id -u` -v "$PWD/diagrams:/workspace" \
  -v "$PWD/docs/doc-site/static/architecture:/output" -w /workspace \
  structurizr/structurizr:2026.10.26-noble export -workspace workspace.dsl -format static -output /output
```

The documentation site can then be built with Hugo as described in [`docs/README.md`](https://github.com/COVESA/cdsp/blob/main/docs/README.md). The exported folder is ignored by git.

Open the model in the local viewer while you edit it. Run this from the `diagrams` folder and open [http://localhost:8080](http://localhost:8080):
```shell
docker run -it --rm -p 8080:8080 -u `id -u` -v $PWD:/usr/local/structurizr \
  structurizr/structurizr:2026.10.26-noble local
```

The viewer reloads the model when the page is refreshed. It writes `workspace.json` and a `.structurizr` folder next to the model; both are ignored by git.
