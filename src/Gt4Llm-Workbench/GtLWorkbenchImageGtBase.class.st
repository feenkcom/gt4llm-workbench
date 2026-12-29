"
I am what the workbench image knows of the GT it runs on: its release (a tag such as v1.1.733) and whether GT's own baselines load the workbench.

I answer one question while the setting First GT release with the workbench is empty: which GT releases carry no workbench code ({{gtMethod:GtLWorkbenchImageGtBase>>#agentImageCodeOfRelease:}}). When GT's baselines do not load the workbench, it was loaded on top of this GT, so this release and every older one carry none; otherwise, and without BaselineOfGToolkit (whether GT ships the workbench is then unknown), the code of a release is unknown.

{{gtMethod:GtLWorkbenchImageGtBase class>>#current}} reads the running image; the workbench system holds me ({{gtMethod:GtLWorkbenchSystem>>#workbenchImageGtBase}}), and examples give me as facts ({{gtMethod:GtLWorkbenchImageGtBase class>>#version:shipsTheWorkbench:}}).
"
Class {
	#name : 'GtLWorkbenchImageGtBase',
	#superclass : 'Object',
	#instVars : [
		'version',
		'shipsTheWorkbench'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkbenchImageGtBase class >> current [
	^ self
		version: self currentVersionTag
		shipsTheWorkbench: self currentGtShipsTheWorkbench
]

{ #category : 'accessing' }
GtLWorkbenchImageGtBase class >> currentGtShipsTheWorkbench [
	^ self
		gtShipsTheWorkbenchFrom: 'GToolkit'
		listing: [ :aProjectName | self namesListedByBaselineOf: aProjectName ]
]

{ #category : 'accessing' }
GtLWorkbenchImageGtBase class >> currentVersionTag [
	"The release of the running GT as a tag; nil outside GT. A development image answers the release it was built after."

	| aVersion |
	aVersion := (Smalltalk at: #GtImage ifAbsent: [ ^ nil ]) version.
	^ 'v' , aVersion major printString , '.' , aVersion minor printString , '.'
		, aVersion patch printString
]

{ #category : 'accessing' }
GtLWorkbenchImageGtBase class >> gtShipsTheWorkbenchFrom: aRootProjectName listing: aBlock [
	"Whether GT's own baselines load the workbench: the projects the root baseline names, and those they name in turn, name the workbench's baseline or one of its packages. nil when the root is not loaded. aBlock answers the names a project's baseline lists, or nil for a name that is not a loaded baseline; the examples give it."

	| theSeen theNext |
	(aBlock value: aRootProjectName) ifNil: [ ^ nil ].
	theSeen := Set with: aRootProjectName.
	theNext := OrderedCollection with: aRootProjectName.
	[ theNext isEmpty ]
		whileFalse: [ (aBlock value: theNext removeFirst)
				ifNotNil: [ :theNames | 
					(theNames includesAny: self workbenchNames) ifTrue: [ ^ true ].
					theNames
						do: [ :aName | 
							(theSeen includes: aName)
								ifFalse: [ theSeen add: aName.
									theNext add: aName ] ] ] ].
	^ false
]

{ #category : 'accessing' }
GtLWorkbenchImageGtBase class >> namesListedBy: aBaseline [
	"The projects and packages aBaseline lists; nil when its spec cannot be read, so that one broken baseline of the image leaves the others to answer."

	| aSpec theNames |
	aSpec := [ aBaseline project version spec ] on: Error do: [ :anError | ^ nil ].
	theNames := OrderedCollection new.
	aSpec packages map values
		do: [ :each | 
			each
				projectDo: [ :aProject | theNames add: aProject name ]
				packageDo: [ :aPackage | theNames add: aPackage name ]
				groupDo: [ :aGroup |  ] ].
	^ theNames asArray
]

{ #category : 'accessing' }
GtLWorkbenchImageGtBase class >> namesListedByBaselineOf: aProjectName [
	^ self
		namesListedBy: (Smalltalk globals
				at: ('BaselineOf' , aProjectName) asSymbol
				ifAbsent: [ ^ nil ])
]

{ #category : 'instance creation' }
GtLWorkbenchImageGtBase class >> unknown [
	^ self version: nil shipsTheWorkbench: nil
]

{ #category : 'instance creation' }
GtLWorkbenchImageGtBase class >> version: aTagOrNil shipsTheWorkbench: aBooleanOrNil [
	^ self new setVersion: aTagOrNil shipsTheWorkbench: aBooleanOrNil
]

{ #category : 'accessing' }
GtLWorkbenchImageGtBase class >> workbenchNames [
	"The workbench's baseline project and its packages, as a baseline names them (GtLWorkbenchPackages class>>#packageNames)."

	^ GtLWorkbenchPackages packageNames copyWith: 'Gt4LlmWorkbench'
]

{ #category : 'code policy' }
GtLWorkbenchImageGtBase >> agentImageCodeOfRelease: aTag [
	"What the workbench image knows of a release's workbench code without the setting First GT release with the workbench."

	(shipsTheWorkbench = false
		and: [ version notNil
				and: [ (GtLReleaseImageSource tag: version isAtLeast: aTag) = true ] ])
		ifTrue: [ ^ GtLAgentImageCode
				none: 'GT release ' , aTag , ' is not newer than ' , version
						, ', the GT of this workbench image, whose baselines do not load the workbench' ].
	^ GtLAgentImageCode
		unknown: 'the setting First GT release with the workbench is empty: the workbench image does not know which releases carry it'
]

{ #category : 'views' }
GtLWorkbenchImageGtBase >> gtFactsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Facts';
		priority: 10;
		question: 'Which GT does the workbench image run on, and does GT itself load the workbench, so which releases does the workbench image know to carry no workbench code?';
		items: [ {'GT release' -> (version ifNil: [ 'unknown' ]).
				'GT ships the workbench'
					-> (shipsTheWorkbench
							ifNil: [ 'unknown' ]
							ifNotNil: [ :aBoolean | aBoolean printString ]).
				'Releases known without workbench code'
					-> ((shipsTheWorkbench = false and: [ version notNil ])
							ifTrue: [ version , ' and older' ]
							ifFalse: [ 'none' ])} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 280;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'printing' }
GtLWorkbenchImageGtBase >> printOn: aStream [
	aStream nextPutAll: 'GT '.
	aStream nextPutAll: (version ifNil: [ 'of unknown version' ]).
	shipsTheWorkbench
		ifNotNil: [ :aBoolean | 
			aStream
				nextPutAll: (aBoolean
						ifTrue: [ ', ships the workbench' ]
						ifFalse: [ ', the workbench loaded on top' ]) ]
]

{ #category : 'initialization' }
GtLWorkbenchImageGtBase >> setVersion: aTagOrNil shipsTheWorkbench: aBooleanOrNil [
	version := aTagOrNil.
	shipsTheWorkbench := aBooleanOrNil
]

{ #category : 'accessing' }
GtLWorkbenchImageGtBase >> shipsTheWorkbench [
	^ shipsTheWorkbench
]

{ #category : 'accessing' }
GtLWorkbenchImageGtBase >> version [
	^ version
]
