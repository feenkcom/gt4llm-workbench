"Tonel export of the two workbench packages, of the optional package Gt4Llm-Workbench-Requirements and of the repository's baseline BaselineOfGt4LlmWorkbench when they are loaded, and of any extra package names in {{EXTRA}} (space separated, may be empty; a name already exported is skipped) into '{{DIR}}' (must not exist)."
| dir names |
dir := '{{DIR}}' asFileReference.
dir exists ifTrue: [ ^ 'exists already' ].
dir ensureCreateDirectory.
names := OrderedCollection withAll: #('Gt4Llm-Workbench-Session' 'Gt4Llm-Workbench').
#('Gt4Llm-Workbench-Requirements' 'BaselineOfGt4LlmWorkbench') do: [ :aName |
	(PackageOrganizer default packageNamed: aName ifAbsent: [ nil ])
		ifNotNil: [ names add: aName ] ].
('{{EXTRA}}' substrings: ' ') do: [ :aName | (names includes: aName) ifFalse: [ names add: aName ] ].
names do: [ :aName | | aPackage aVersion |
	aPackage := MCPackage named: aName.
	aVersion := MCVersion
		package: aPackage
		info: (MCVersionInfo name: aName , '-export' id: UUID new message: 'workbench export' date: Date today time: Time now author: 'workbench-tools' ancestors: #() stepChildren: #())
		snapshot: aPackage snapshot
		dependencies: #().
	TonelWriter fileOut: aVersion on: dir ].
dir children collect: #basename
