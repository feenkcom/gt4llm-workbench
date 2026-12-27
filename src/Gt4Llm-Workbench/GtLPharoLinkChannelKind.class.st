"
I am the PharoLink kind of control channel: the workbench image reaches the agent image through the image's PharoLink server.

I make {{gtClass:GtLPharoLinkControlChannel}}s, and I am the kind a work session uses when its spec names none ({{gtMethod:GtLWorkSession>>#controlChannelKind}}).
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
