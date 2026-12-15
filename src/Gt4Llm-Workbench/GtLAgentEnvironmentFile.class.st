"
I hold the values of an agent's environment variables for one launch, outside every session folder. I write them into a file only my owner can read (0600 in a 0700 folder), in my shell's assignments (GtLShellDialect), and the wrapper reads me and deletes me before the agent starts, so no value ends up in a wrapper, a trace or a journal.
"
Class {
	#name : 'GtLAgentEnvironmentFile',
	#superclass : 'Object',
	#instVars : [
		'file',
		'variables',
		'shell'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentEnvironmentFile class >> file: aFileReference variables: aDictionary [
	^ self new setFile: aFileReference variables: aDictionary
]

{ #category : 'accessing' }
GtLAgentEnvironmentFile >> file [
	^ file
]

{ #category : 'views' }
GtLAgentEnvironmentFile >> gtVariableNamesFor: aView [
	<gtView>
	^ aView list
		title: 'Variables';
		priority: 10;
		items: [ variables keys asSortedCollection asArray ];
		itemText: [ :aName | aName ]
]

{ #category : 'printing' }
GtLAgentEnvironmentFile >> printOn: aStream [
	aStream
		nextPutAll: 'Agent environment file ';
		nextPutAll: file fullName;
		nextPutAll: ' (';
		print: variables size;
		nextPutAll: ' variables)'
]

{ #category : 'initialization' }
GtLAgentEnvironmentFile >> setFile: aFileReference variables: aDictionary [
	file := aFileReference.
	variables := aDictionary
]

{ #category : 'accessing' }
GtLAgentEnvironmentFile >> shell: aShellDialect [
	shell := aShellDialect
]

{ #category : 'accessing' }
GtLAgentEnvironmentFile >> variables [
	^ variables
]

{ #category : 'writing' }
GtLAgentEnvironmentFile >> write [
	file parent ensureCreateDirectory.
	file fileSystem store gtlMakeOwnerOnly: file parent path.
	file
		ensureDelete;
		ensureCreateFile.
	file fileSystem store gtlMakeOwnerOnly: file path.
	file
		writeStreamDo: [ :aStream | aStream nextPutAll: (shell environmentFileContentsOf: variables) ].
	GtLCurrentStepRecord value
		ifNotNil: [ :aRecord | aRecord changedFile: file by: #written ]
]
