"
I am the kind of control channel between the manager and a session image (PharoLink; an MCP channel would be another subclass). I name the service the channel connects to and make the channel.
"
Class {
	#name : 'GtLControlChannelKind',
	#superclass : 'GtLWorkbenchStrategy',
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'testing' }
GtLControlChannelKind class >> isAbstract [
	^ self == GtLControlChannelKind
]

{ #category : 'persistence' }
GtLControlChannelKind class >> jsonRole [
	^ #controlChannel
]

{ #category : 'connecting' }
GtLControlChannelKind >> newChannel [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLControlChannelKind >> serviceName [
	^ 'control'
]
