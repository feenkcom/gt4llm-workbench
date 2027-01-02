"Reads {{FILE}} the way the requirements catalog reads the workbench's doc/requirements.ston (GtLRequirementCatalog>>#load, with STON), and checks that every requirement id an example names in its gtLRequirement: pragma is in it (the fixtures of the catalog's own examples name unknown ids on purpose). Answers 'entries N problem P unknown M ids'; a file that does not parse gives entries 0 and its problem."
| aCatalog theIds theUnknown |
aCatalog := GtLRequirementCatalog workbench.
aCatalog dataFile: '{{FILE}}' asFileReference.
aCatalog load.
theIds := Set new.
((Pragma allNamed: #gtLRequirement:) reject: [ :each | each method methodClass name endsWith: 'Fixture' ]) do: [ :each | theIds addAll: (aCatalog idsIn: each arguments first) ].
theUnknown := (theIds reject: [ :each | aCatalog includesId: each ]) asSortedCollection asArray.
'entries ' , aCatalog requirements size printString , ' problem ' , aCatalog problem printString
	, ' unknown ' , theUnknown size printString , ' ' , theUnknown printString
