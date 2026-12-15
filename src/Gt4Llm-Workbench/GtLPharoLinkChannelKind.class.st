"
I am the PharoLink kind of control channel: the manager reaches a session image through PharoLink, and I make those channels (GtLPharoLinkControlChannel) for a spec that names me.
"
Class {
	#name : 'GtLPharoLinkChannelKind',
	#superclass : 'GtLControlChannelKind',
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'persistence' }
GtLPharoLinkChannelKind class >> jsonType [
	^ 'pharoLink'
]

{ #category : 'accessing' }
GtLPharoLinkChannelKind >> label [
	^ 'PharoLink'
]

{ #category : 'connecting' }
GtLPharoLinkChannelKind >> newChannel [
	^ GtLPharoLinkControlChannel new
]
