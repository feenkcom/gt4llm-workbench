"Tonel export of the workbench's packages, as the loaded baseline BaselineOfGt4LlmWorkbench lists them (a listed package that is not loaded, such as the optional Gt4Llm-Workbench-Requirements, is left out), of the baseline itself, and of any extra package names in {{EXTRA}} (space separated, may be empty or left out; a name already exported is skipped, and a name that is not a loaded package is only reported) into '{{DIR}}' (must not exist). Refuses without the baseline: it is the list of the workbench's packages."
| dir names missing baseline |
baseline := Smalltalk globals at: #BaselineOfGt4LlmWorkbench ifAbsent: [ ^ 'refused: BaselineOfGt4LlmWorkbench is not loaded; it lists the packages to export' ].
dir := '{{DIR}}' asFileReference.
dir exists ifTrue: [ ^ 'exists already' ].
dir ensureCreateDirectory.
names := OrderedCollection withAll: ((baseline project version packages collect: [ :each | each name ])
	select: [ :aName | (PackageOrganizer default packageNamed: aName ifAbsent: [ nil ]) notNil ]).
names add: 'BaselineOfGt4LlmWorkbench'.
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
