"
I am the kind of control channel a work session's spec names: how the workbench image reaches its agent image.

I am a typed record (role controlChannel), so the spec keeps me by type, and I make the channels of my kind ({{gtMethod:GtLControlChannelKind>>#newChannel}}) for the image service named control. {{gtClass:GtLPharoLinkChannelKind}} is the one kind, and the default of a spec that names none.
"
Class {
	#name : 'GtLControlChannelKind',
	#superclass : 'GtLTypedRecord',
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
