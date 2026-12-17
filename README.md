# Information Models

[![Publisering på main](https://github.com/samt-x/information-models/actions/workflows/ontology-preview.yml/badge.svg?branch=main&event=push)](https://github.com/samt-x/information-models/actions/workflows/ontology-preview.yml?query=branch%3Amain+event%3Apush)
[![LinkML-validering på main](https://github.com/samt-x/information-models/actions/workflows/validate-linkml.yml/badge.svg?branch=main&event=push)](https://github.com/samt-x/information-models/actions/workflows/validate-linkml.yml?query=branch%3Amain+event%3Apush)

## Modeller

Modellene er skrevet i LinkML-format. Nå finnes følgende modeller:

- [Kjerne](linkml/kjerne.yaml)
- [Opplæring](linkml/opplaring.yaml)

### Ontologier

OWL-modeller og dokumentasjon blir generert med GitHub Actions automatisk ved endringer. Hver LinkML-modell eksporteres som en OWL-ontologi i to formater:

| Modell | Turtle OWL | RDF/XML |
| --- | --- | --- |
| Kjerne | [kjerne.owl.ttl](https://github.com/samt-x/information-models/blob/gh-pages/linkml/kjerne.owl.ttl) · [Råfil](https://samt-x.github.io/information-models/linkml/kjerne.owl.ttl) | [kjerne.rdf](https://github.com/samt-x/information-models/blob/gh-pages/linkml/kjerne.rdf) · [Råfil](https://samt-x.github.io/information-models/linkml/kjerne.rdf) |
| Opplæring | [opplaring.owl.ttl](https://github.com/samt-x/information-models/blob/gh-pages/linkml/opplaring.owl.ttl) · [Råfil](https://samt-x.github.io/information-models/linkml/opplaring.owl.ttl) | [opplaring.rdf](https://github.com/samt-x/information-models/blob/gh-pages/linkml/opplaring.rdf) · [Råfil](https://samt-x.github.io/information-models/linkml/opplaring.rdf) |

## Verktøy

Du kan enten redigere LinkML-filene manuelt (i feks Visual Studio Code), eller bruke [LinkML Modeler](https://samt-x.github.io/information-models/linkml-modeler/) til å redigere dem. Åpne `linkml/` med **Open Local Folder** i [LinkML Modeler](https://samt-x.github.io/information-models/linkml-modeler/). Gi nettleseren skrivetilgang for å lagre endringer i de lokale YAML-filene med **Save**.

Om du ønsker å utforske modellene, kan du bruke [LinkML-dokumentasjon](https://samt-x.github.io/information-models/) som genereres direkte ut fra LinkML-modellene.

De eksporterte OWL-modellene blir også tilgjengelig i følgende verktøy:

- [Ontology Explorer](https://samt-x.github.io/information-models/ontology-explorer/) – _Slå opp en klasse og les om egenskapene dens._
- [Reactodia](https://samt-x.github.io/information-models/reactodia/) – _Utforsk modellen som et diagram og følg relasjonene fra klasse til klasse._
- [Microsoft Ontology Playground](https://samt-x.github.io/information-models/ontology-playground/) – _Undersøk feltene i en klasse, eller bruk stifinneren til å se hvordan klasser henger sammen._
