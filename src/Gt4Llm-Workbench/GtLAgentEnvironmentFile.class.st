"
I am the file that carries the values of an agent's environment variables for one launch.

A Terminal or detached launch, and the workbench agent, write me ({{gtMethod:GtLAgentEnvironmentFile>>#write}}) outside every session folder, into the workbench's private folder ({{gtMethod:GtLWorkbench>>#privateDirectory}}), readable by the owner only (0600 in a 0700 folder), as assignments of the host's shell ({{gtClass:GtLShellDialect}}). The wrapper script reads and deletes me before the agent starts, so no value ends up in a wrapper, a trace or a journal. My Variables view shows the names only.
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
	file fileSystem store gtlEnsurePrivateDirectory: file parent path.
	file
		ensureDelete;
		ensureCreateFile.
	file fileSystem store gtlMakeOwnerOnly: file path.
	file
		writeStreamDo: [ :aStream | aStream nextPutAll: (shell environmentFileContentsOf: variables) ].
	GtLCurrentStepRecord value
		ifNotNil: [ :aRecord | aRecord changedFile: file by: #written ]
]
