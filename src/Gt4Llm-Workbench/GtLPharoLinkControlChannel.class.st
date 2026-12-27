"
I am a control channel over PharoLink: the workbench image evaluates Smalltalk in the agent image through the image's PharoLink server.

I connect to 127.0.0.1 only, the address that server listens on ({{gtClass:GtLLoopbackPharoLinkServer}}), never to a name that may resolve to another address. I open the connection when I connect and release it when I close.
"
Class {
	#name : 'GtLPharoLinkControlChannel',
	#superclass : 'GtLControlChannel',
	#instVars : [
		'application'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'private' }
GtLPharoLinkControlChannel >> open [
	"The agent image's PharoLink server listens on 127.0.0.1 only (GtLLoopbackPharoLinkServer): the channel connects to that address, never to a name that may resolve to another one."

	| aSettings |
	aSettings := LanguageLinkSettings pharoDefaultSettings.
	aSettings
		serverProcessClass: LanguageLinkManualProcess;
		serverSocketAddress: (LanguageLinkSocketAddress from: '127.0.0.1:' , port printString).
	application := PharoLinkApplication newWith: aSettings.
	application start
]

{ #category : 'private' }
GtLPharoLinkControlChannel >> primitiveEvaluate: aSourceString [
	^ application evaluateAndWait: aSourceString
]

{ #category : 'private' }
GtLPharoLinkControlChannel >> releaseConnection [
	application
		ifNotNil: [ :anApplication | 
			[ anApplication stop ]
				on: Error
				do: [ :anError | lastError := anError messageText ] ].
	application := nil
]
