"
I am what the manager knows of the workbench code of a session image: whether the image has workbench code (presence: #present, #absent or #unknown), its code version when known (GtLStartupRun class>>codeVersion of that code), the digest of code a manager pushed, and how this is known (origin).
Before the first start the image source says what it can (GtLImageSource>>sessionImageCodeIn:); after a start the image's status says it (fromStatus:). A GtLCodeSync evaluates its load decision with me standing for the image's GtLStartupRun class (asImagesRunClass).
"
Class {
	#name : 'GtLSessionImageCode',
	#superclass : 'Object',
	#instVars : [
		'presence',
		'codeVersion',
		'codeDigest',
		'origin',
		'contract'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'explaining' }
GtLSessionImageCode class >> codeVersionExplanation [
	^ 'A code version numbers the workbench code an image carries (GtLStartupRun class>>#codeVersion). It counts what the manager relies on in the image: the session.json it reads, the status and the files it writes, the code the manager evaluates there. It is raised when that changes, not at every change of the code; the digest of the loaded code tells two loads of one version apart. Push when the image''s code is older compares code versions, and code from before them counts as 0.'
]

{ #category : 'instance creation' }
GtLSessionImageCode class >> fromStatus: anImageStatus [
	"The code a start ran with: its status is written by the workbench code of the image, so the image has some; a status without a code version is of code from before code versions (0)."

	^ (self
		version: (anImageStatus codeVersion ifNil: [ 0 ])
		origin: 'the status of its last start')
		codeDigest: anImageStatus codeDigest;
		contract: (GtLImageContract fromStatus: anImageStatus);
		yourself
]

{ #category : 'instance creation' }
GtLSessionImageCode class >> none: anOrigin [
	^ self new
		setPresence: #absent
		codeVersion: nil
		origin: anOrigin
]

{ #category : 'instance creation' }
GtLSessionImageCode class >> unknown: anOrigin [
	^ self new
		setPresence: #unknown
		codeVersion: nil
		origin: anOrigin
]

{ #category : 'instance creation' }
GtLSessionImageCode class >> version: anIntegerOrNil origin: anOrigin [
	"Workbench code of the given version, or of an unknown one (nil)."

	^ self new
		setPresence: #present
		codeVersion: anIntegerOrNil
		origin: anOrigin
]

{ #category : 'load decision' }
GtLSessionImageCode >> asImagesRunClass [
	"What a code sync's load decision gets for the image's GtLStartupRun class: nil for an image without workbench code, else I, who answer codeVersion and loadedCodeDigest as that class does."

	^ self isKnownWithoutWorkbenchCode ifTrue: [ nil ] ifFalse: [ self ]
]

{ #category : 'accessing' }
GtLSessionImageCode >> codeDigest [
	"The digest of the code a manager pushed into the image; nil for the image's own code."

	^ codeDigest
]

{ #category : 'accessing' }
GtLSessionImageCode >> codeDigest: aStringOrNil [
	codeDigest := aStringOrNil
]

{ #category : 'accessing' }
GtLSessionImageCode >> codeVersion [
	"The code version of the image's workbench code, or nil when unknown."

	^ codeVersion
]

{ #category : 'accessing' }
GtLSessionImageCode >> contract [
	"The image→manager contract of the code a start ran with (GtLImageContract), or nil before a start."

	^ contract
]

{ #category : 'accessing' }
GtLSessionImageCode >> contract: anImageContract [
	contract := anImageContract
]

{ #category : 'accessing' }
GtLSessionImageCode >> description [
	| aText |
	aText := self isUnknown
			ifTrue: [ 'unknown workbench code' ]
			ifFalse: [ self isKnownWithoutWorkbenchCode
					ifTrue: [ 'no workbench code' ]
					ifFalse: [ codeVersion
							ifNil: [ 'workbench code at an unknown code version' ]
							ifNotNil: [ 'workbench code at code version ' , codeVersion printString ] ] ].
	(self isKnownWithWorkbenchCode and: [ codeDigest notNil ])
		ifTrue: [ aText := aText , ', pushed by a manager' ].
	^ aText , ' (' , origin , ')'
]

{ #category : 'gt-extensions' }
GtLSessionImageCode >> gtContractFor: aView [
	<gtView>
	contract ifNil: [ ^ aView empty ].
	^ (contract gtPartsFor: aView) priority: 20
]

{ #category : 'gt-extensions' }
GtLSessionImageCode >> gtFactsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Code';
		priority: 10;
		question: 'Which workbench code does the session image have, as far as the manager knows, how is it known, and what is a code version?';
		items: [ {'Workbench code' -> self presenceText.
				'Code version of the image'
					-> (codeVersion ifNil: [ 'unknown' ] ifNotNil: [ :aVersion | aVersion printString ]).
				'Code version of this manager' -> GtLStartupRun codeVersion printString.
				'Pushed digest' -> (codeDigest ifNil: [ 'none: the image''s own code' ]).
				'Known from' -> origin.
				'What a code version is' -> self class codeVersionExplanation} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 200;
		column: 'Value' text: [ :each | each value ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLSessionImageCode >> isKnownEnoughForALoadDecision [
	"The startup script's load decision needs to know whether the image has workbench code and, when it has, its code version."

	^ self isKnownWithoutWorkbenchCode
		or: [ self isKnownWithWorkbenchCode and: [ codeVersion notNil ] ]
]

{ #category : 'testing' }
GtLSessionImageCode >> isKnownWithWorkbenchCode [
	^ presence = #present
]

{ #category : 'testing' }
GtLSessionImageCode >> isKnownWithoutWorkbenchCode [
	^ presence = #absent
]

{ #category : 'testing' }
GtLSessionImageCode >> isUnknown [
	^ presence = #unknown
]

{ #category : 'load decision' }
GtLSessionImageCode >> loadedCodeDigest [
	^ codeDigest
]

{ #category : 'accessing' }
GtLSessionImageCode >> origin [
	"How the manager knows: the image source, the settings, the status of the last start."

	^ origin
]

{ #category : 'accessing' }
GtLSessionImageCode >> presenceText [
	^ self isUnknown
		ifTrue: [ 'unknown' ]
		ifFalse: [ self isKnownWithWorkbenchCode ifTrue: [ 'yes' ] ifFalse: [ 'no' ] ]
]

{ #category : 'printing' }
GtLSessionImageCode >> printOn: aStream [
	aStream nextPutAll: self description
]

{ #category : 'initialization' }
GtLSessionImageCode >> setPresence: aSymbol codeVersion: anIntegerOrNil origin: aString [
	presence := aSymbol.
	codeVersion := anIntegerOrNil.
	origin := aString
]
