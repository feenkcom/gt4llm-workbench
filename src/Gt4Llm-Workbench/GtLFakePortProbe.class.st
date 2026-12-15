"
I answer which ports listen from the processes of a GtLFakeProcessRunner.
"
Class {
	#name : 'GtLFakePortProbe',
	#superclass : 'GtLPortProbe',
	#instVars : [
		'runner',
		'connections'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'instance creation' }
GtLFakePortProbe class >> runner: aFakeProcessRunner [
	^ self new setRunner: aFakeProcessRunner
]

{ #category : 'probing' }
GtLFakePortProbe >> answersMcpAt: aPort [
	self connections add: aPort.
	^ (runner imageHoldingPort: aPort)
		ifNil: [ false ]
		ifNotNil: [ :aProcess | aProcess isHanging not ]
]

{ #category : 'probing' }
GtLFakePortProbe >> canBind: aPort [
	^ (runner isPortHeld: aPort) not
]

{ #category : 'accessing' }
GtLFakePortProbe >> connections [
	"The ports I connected to, in order: a real probe opens a connection that the image must accept and close."

	^ connections ifNil: [ connections := OrderedCollection new ]
]

{ #category : 'probing' }
GtLFakePortProbe >> isListening: aPort [
	self connections add: aPort.
	^ runner acceptsConnectionsOn: aPort
]

{ #category : 'initialization' }
GtLFakePortProbe >> setRunner: aFakeProcessRunner [
	runner := aFakeProcessRunner
]
