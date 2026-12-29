"
I am what the workbench image knows of the workbench code of one agent image.

I say whether the image has workbench code at all (yes, no or unknown), its code version when known ({{gtMethod:GtLAgentImageStartup class>>#codeVersion}} of that code), the digest of the code it loaded from a workbench image (none for the image's own code), and how this is known (the origin, such as the image's release or the status of its last start). Before the first start the workbench image makes me from what it knows of the image's source ({{gtMethod:GtLAgentImageCode class>>#version:origin:}}, {{gtMethod:GtLAgentImageCode class>>#none:}}, {{gtMethod:GtLAgentImageCode class>>#unknown:}}); after a start, from the image's status ({{gtMethod:GtLAgentImageCode class>>#fromStatus:}}), with the image's contract.

I exist so that the workbench image can say before a start what a {{gtClass:GtLCodePolicy}} will do: its load decision is evaluated with me standing for the image's {{gtClass:GtLAgentImageStartup}} class ({{gtMethod:GtLAgentImageCode>>#asImagesRunClass}}), since I answer codeVersion and loadedCodeDigest as that class does. When I know too little ({{gtMethod:GtLAgentImageCode>>#isKnownEnoughForALoadDecision}}), the start decides. My Code view explains what a code version is ({{gtMethod:GtLAgentImageCode class>>#codeVersionExplanation}}).
"
Class {
	#name : 'GtLAgentImageCode',
	#superclass : 'Object',
	#instVars : [
		'presence',
		'codeVersion',
		'codeDigest',
		'origin',
		'contract'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'explaining' }
GtLAgentImageCode class >> codeVersionExplanation [
	^ 'A code version numbers the workbench code an image carries (GtLAgentImageStartup class>>#codeVersion). It counts what the workbench image relies on in the image: the session.json it reads, the status and the files it writes, the code the workbench image evaluates there. It is raised when that changes, not at every change of the code; the digest of the loaded code tells two loads of one version apart. Take it if newer compares code versions, and code that names no code version counts as 0; Keep its own code needs code version '
		, GtLOwnCodePolicy oldestOwnCodeVersion printString
		, ' or above. The choice is about the workbench packages that agent images run, not about all the code of the workbench image: the client packages of the work session load wherever the image lacks them, and gt4llm and the user''s own code never move.'
]

{ #category : 'instance creation' }
GtLAgentImageCode class >> fromStatus: aStartupStatus [
	"The code a start ran with: its status is written by the workbench code of the image, so the image has some; a status without a code version is of code that names none, which counts as 0."

	^ (self
		version: (aStartupStatus codeVersion ifNil: [ 0 ])
		origin: 'the status of its last start')
		codeDigest: aStartupStatus codeDigest;
		contract: (GtLImageContract fromStatus: aStartupStatus);
		yourself
]

{ #category : 'instance creation' }
GtLAgentImageCode class >> none: anOrigin [
	^ self new
		setPresence: #absent
		codeVersion: nil
		origin: anOrigin
]

{ #category : 'instance creation' }
GtLAgentImageCode class >> unknown: anOrigin [
	^ self new
		setPresence: #unknown
		codeVersion: nil
		origin: anOrigin
]

{ #category : 'instance creation' }
GtLAgentImageCode class >> version: anIntegerOrNil origin: anOrigin [
	"Workbench code of the given version, or of an unknown one (nil)."

	^ self new
		setPresence: #present
		codeVersion: anIntegerOrNil
		origin: anOrigin
]

{ #category : 'load decision' }
GtLAgentImageCode >> asImagesRunClass [
	"What a code policy's load decision gets for the image's GtLAgentImageStartup class: nil for an image without workbench code, else I, who answer codeVersion and loadedCodeDigest as that class does."

	^ self isKnownWithoutWorkbenchCode ifTrue: [ nil ] ifFalse: [ self ]
]

{ #category : 'accessing' }
GtLAgentImageCode >> codeDigest [
	"The digest of the code the image loaded from a workbench image; nil for the image's own code."

	^ codeDigest
]

{ #category : 'accessing' }
GtLAgentImageCode >> codeDigest: aStringOrNil [
	codeDigest := aStringOrNil
]

{ #category : 'accessing' }
GtLAgentImageCode >> codeVersion [
	"The code version of the image's workbench code, or nil when unknown."

	^ codeVersion
]

{ #category : 'accessing' }
GtLAgentImageCode >> contract [
	"The image→workbench image contract of the code a start ran with (GtLImageContract), or nil before a start."

	^ contract
]

{ #category : 'accessing' }
GtLAgentImageCode >> contract: anImageContract [
	contract := anImageContract
]

{ #category : 'accessing' }
GtLAgentImageCode >> description [
	| aText |
	aText := self isUnknown
			ifTrue: [ 'unknown workbench code' ]
			ifFalse: [ self isKnownWithoutWorkbenchCode
					ifTrue: [ 'no workbench code' ]
					ifFalse: [ codeVersion
							ifNil: [ 'workbench code at an unknown code version' ]
							ifNotNil: [ 'workbench code at code version ' , codeVersion printString ] ] ].
	(self isKnownWithWorkbenchCode and: [ codeDigest notNil ])
		ifTrue: [ aText := aText , ', loaded from a workbench image' ].
	^ aText , ' (' , origin , ')'
]

{ #category : 'gt-extensions' }
GtLAgentImageCode >> gtContractFor: aView [
	<gtView>
	contract ifNil: [ ^ aView empty ].
	^ (contract gtPartsFor: aView) priority: 20
]

{ #category : 'gt-extensions' }
GtLAgentImageCode >> gtFactsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Code';
		priority: 10;
		question: 'Which workbench code does the agent image have, as far as the workbench image knows, how is it known, and what is a code version?';
		items: [ {'Workbench code' -> self presenceText.
				'Code version of the image'
					-> (codeVersion ifNil: [ 'unknown' ] ifNotNil: [ :aVersion | aVersion printString ]).
				'Code version of this workbench image'
					-> GtLAgentImageStartup codeVersion printString.
				'Loaded digest' -> (codeDigest ifNil: [ 'none: the image''s own code' ]).
				'Known from' -> origin.
				'What a code version is' -> self class codeVersionExplanation} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 200;
		column: 'Value' text: [ :each | each value ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLAgentImageCode >> isKnownEnoughForALoadDecision [
	"The startup script's load decision needs to know whether the image has workbench code and, when it has, its code version."

	^ self isKnownWithoutWorkbenchCode
		or: [ self isKnownWithWorkbenchCode and: [ codeVersion notNil ] ]
]

{ #category : 'testing' }
GtLAgentImageCode >> isKnownWithWorkbenchCode [
	^ presence = #present
]

{ #category : 'testing' }
GtLAgentImageCode >> isKnownWithoutWorkbenchCode [
	^ presence = #absent
]

{ #category : 'testing' }
GtLAgentImageCode >> isUnknown [
	^ presence = #unknown
]

{ #category : 'load decision' }
GtLAgentImageCode >> loadedCodeDigest [
	^ codeDigest
]

{ #category : 'accessing' }
GtLAgentImageCode >> origin [
	"How the workbench image knows: the image source, the settings, the status of the last start."

	^ origin
]

{ #category : 'accessing' }
GtLAgentImageCode >> presenceText [
	^ self isUnknown
		ifTrue: [ 'unknown' ]
		ifFalse: [ self isKnownWithWorkbenchCode ifTrue: [ 'yes' ] ifFalse: [ 'no' ] ]
]

{ #category : 'printing' }
GtLAgentImageCode >> printOn: aStream [
	aStream nextPutAll: self description
]

{ #category : 'initialization' }
GtLAgentImageCode >> setPresence: aSymbol codeVersion: anIntegerOrNil origin: aString [
	presence := aSymbol.
	codeVersion := anIntegerOrNil.
	origin := aString
]
