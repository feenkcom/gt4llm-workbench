"Tonel export of the two workbench packages, of the optional package Gt4Llm-Workbench-Requirements and of the repository's baseline BaselineOfGt4LlmWorkbench when they are loaded, and of any extra package names in {{EXTRA}} (space separated, may be empty or left out; a name already exported is skipped, and a name that is not a loaded package is only reported) into '{{DIR}}' (must not exist)."
| dir names missing |
dir := '{{DIR}}' asFileReference.
dir exists ifTrue: [ ^ 'exists already' ].
dir ensureCreateDirectory.
names := OrderedCollection withAll: #('Gt4Llm-Workbench-Session' 'Gt4Llm-Workbench').
#('Gt4Llm-Workbench-Requirements' 'BaselineOfGt4LlmWorkbench') do: [ :aName |
	(PackageOrganizer default packageNamed: aName ifAbsent: [ nil ])
		ifNotNil: [ names add: aName ] ].
missing := OrderedCollection new.
('{{EXTRA}}' substrings: ' ') do: [ :aName |
	((aName beginsWith: '{{') or: [ names includes: aName ]) ifFalse: [
		(PackageOrganizer default packageNamed: aName ifAbsent: [ nil ])
			ifNil: [ missing add: aName ]
			ifNotNil: [ names add: aName ] ] ].
names do: [ :aName | | aPackage aVersion |
	aPackage := MCPackage named: aName.
	aVersion := MCVersion
		package: aPackage
		info: (MCVersionInfo name: aName , '-export' id: UUID new message: 'workbench export' date: Date today time: Time now author: 'workbench-tools' ancestors: #() stepChildren: #())
		snapshot: aPackage snapshot
		dependencies: #().
	TonelWriter fileOut: aVersion on: dir ].
missing isEmpty
	ifTrue: [ dir children collect: #basename ]
	ifFalse: [ (dir children collect: #basename) , { 'not loaded, not exported: ' , (' ' join: missing) } ]
