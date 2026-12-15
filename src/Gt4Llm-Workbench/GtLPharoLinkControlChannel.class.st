"
I am a control channel over PharoLink: the manager evaluates Smalltalk in the session image through its PharoLink server. I open the connection on demand and release it.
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
	| aSettings |
	aSettings := LanguageLinkSettings pharoDefaultSettings.
	aSettings
		serverProcessClass: LanguageLinkManualProcess;
		serverSocketAddress: (LanguageLinkSocketAddress from: 'localhost:' , port printString).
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
