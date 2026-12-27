"
I am one process of the fake operating system of the workbench examples: an agent image, an agent, a long command or another command.

{{gtClass:GtLFakeWorkbenchProcesses}} makes me for each image, agent, long or detached command it starts (a short command such as ps answers without a process) and forgets me when I end; I stand for the real operating system process that a {{gtClass:GtLProcessIdentity}} names. I keep my {{gtMethod:GtLFakeProcess>>#kind}}, the command that started me, the ports I hold ({{gtMethod:GtLFakeProcess>>#ports}}), my parent (for process trees), the signals I got ({{gtMethod:GtLFakeProcess>>#signals}}) and the files I keep open ({{gtMethod:GtLFakeProcess>>#openFiles}}: an image keeps its .changes open, as a real VM does, and here its .image too). A hanging process ({{gtMethod:GtLFakeProcess>>#beHanging}}) ignores TERM, does not answer MCP, and answers on its control channel only after a long wait. Examples reach me through {{gtMethod:GtLFakeWorkbenchProcesses>>#processesOfKind:}} to check what runs and which signals arrived.
"
Class {
	#name : 'GtLFakeProcess',
	#superclass : 'Object',
	#instVars : [
		'identity',
		'kind',
		'command',
		'ports',
		'imageDirectory',
		'signals',
		'isHanging',
		'parentPid',
		'openFiles'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLFakeProcess class >> identity: anIdentity kind: aSymbol command: aCommand [
	^ self new
		setIdentity: anIdentity
		kind: aSymbol
		command: aCommand
]

{ #category : 'accessing' }
GtLFakeProcess >> beHanging [
	isHanging := true
]

{ #category : 'accessing' }
GtLFakeProcess >> command [
	^ command
]

{ #category : 'accessing' }
GtLFakeProcess >> identity [
	^ identity
]

{ #category : 'accessing' }
GtLFakeProcess >> imageDirectory [
	^ imageDirectory
]

{ #category : 'accessing' }
GtLFakeProcess >> imageDirectory: aString [
	imageDirectory := aString
]

{ #category : 'accessing' }
GtLFakeProcess >> isHanging [
	^ isHanging
]

{ #category : 'accessing' }
GtLFakeProcess >> kind [
	^ kind
]

{ #category : 'accessing' }
GtLFakeProcess >> openFiles [
	"A VM keeps the .image and .changes it runs open, as the real one keeps its .changes."

	^ openFiles
		ifNil: [ (kind = #image and: [ imageDirectory notNil ])
				ifTrue: [ | anImageName |
					anImageName := ((command arguments
							detect: [ :each | each endsWith: '.image' ]
							ifNone: [ 'GlamorousToolkit.image' ]) substrings: '/') last.
					{imageDirectory , '/' , anImageName.
						imageDirectory , '/'
							, (anImageName copyReplaceAll: '.image' with: '.changes')} ]
				ifFalse: [ #() ] ]
]

{ #category : 'accessing' }
GtLFakeProcess >> openFiles: thePaths [
	openFiles := thePaths
]

{ #category : 'accessing' }
GtLFakeProcess >> parentPid [
	^ parentPid
]

{ #category : 'accessing' }
GtLFakeProcess >> parentPid: aPid [
	parentPid := aPid
]

{ #category : 'accessing' }
GtLFakeProcess >> pid [
	^ identity pid
]

{ #category : 'accessing' }
GtLFakeProcess >> ports [
	^ ports
]

{ #category : 'accessing' }
GtLFakeProcess >> ports: aCollection [
	ports := aCollection asArray
]

{ #category : 'printing' }
GtLFakeProcess >> printOn: aStream [
	aStream
		nextPutAll: kind;
		nextPutAll: ' process ';
		print: identity pid
]

{ #category : 'initialization' }
GtLFakeProcess >> setIdentity: anIdentity kind: aSymbol command: aCommand [
	identity := anIdentity.
	kind := aSymbol.
	command := aCommand.
	ports := #().
	signals := OrderedCollection new.
	isHanging := false
]

{ #category : 'accessing' }
GtLFakeProcess >> signals [
	^ signals
]

{ #category : 'accessing' }
GtLFakeProcess >> vmSessionId [
	^ identity vmSessionId
]
