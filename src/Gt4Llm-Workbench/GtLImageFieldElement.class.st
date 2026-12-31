"
I am the field of the Image section of the New session form: where the work session's GT image comes from and how it runs.

I show the image sources the workbench offers, with the value the chosen one needs in a box right under them (a release tag, a path, a version; none for the profile's image): for a GT release, the rule that gives its tag (Workbench setting, Latest release, This workbench image's, Fixed tag; {{gtMethod:GtLImageFieldElement>>#chooseRelease:}}) and a line that says which tag that is now and where it comes from (which also says what the release's notes say, so the form leaves those out, {{gtMethod:GtLImageFieldElement>>#notesItShowsOf:}}); under a rule a hint marks the box as holding the tag the rule gives now; a typed tag, or an emptied box, shows its rule at once ({{gtMethod:GtLImageFieldElement>>#imageTextChanged:}}), the agent image code (its three choices, {{gtClass:GtLCodePolicy}}), the window and, when the image has a control service, its port.
"
Class {
	#name : 'GtLImageFieldElement',
	#superclass : 'GtLRequestFieldElement',
	#instVars : [
		'imageChoices',
		'imageSourcePane',
		'imageCaption',
		'releaseChoices',
		'releaseCaption',
		'imageEditor',
		'codePolicyChoices',
		'codePolicyCaption',
		'windowChoices',
		'windowCaption',
		'controlPortPane',
		'controlPortCaption',
		'controlPortEditor',
		'releaseBoxHint'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'editing' }
GtLImageFieldElement >> chooseImage: aChoice [
	request
		useImageChoice: aChoice
		text: (GtLImageSource formChoiceClassAt: aChoice) formDefaultText
]

{ #category : 'editing' }
GtLImageFieldElement >> chooseRelease: aKey [
	"The kind of rule chosen; Fixed tag accepts the tag shown, and while none is known the box starts empty."

	request
		useReleaseChoice: ((GtLReleaseChoice kindNamed: aKey) withTag: request resolvedImageSource tag)
		knownFrom: #accepted
]

{ #category : 'editing' }
GtLImageFieldElement >> controlPortText: aString [
	aString asInteger
		ifNil: [ request allocatePortForService: 'control' ]
		ifNotNil: [ :aPort | request port: aPort forService: 'control' ]
]

{ #category : 'accessing' }
GtLImageFieldElement >> imageCaptionText [
	^ imageCaption text asString
]

{ #category : 'accessing' }
GtLImageFieldElement >> imageChoice [
	^ self activatedChoiceIn: imageChoices
]

{ #category : 'accessing' }
GtLImageFieldElement >> imageText [
	^ imageEditor text asString
]

{ #category : 'editing' }
GtLImageFieldElement >> imageTextChanged: aString [
	"A typed release tag, or an emptied box, which follows the workbench setting, shows its rule and caption at once; the box keeps its text and cursor."

	request useImageChoice: request draftSpec imageSource formChoice text: aString.
	suppressed := true.
	[ self refreshReleaseChoiceOf: request resolvedImageSource ]
		ensure: [ suppressed := false ]
]

{ #category : 'initialization' }
GtLImageFieldElement >> initialize [
	super initialize.
	imageChoices := (self
			newChoices: GtLImageSource formChoices
			onSelect: [ :aChoice | self chooseImage: aChoice ])
			layout: BlFlowLayout horizontal;
			hMatchParent;
			vFitContent;
			yourself.
	imageCaption := (self newWrappedText: '')
			aptitude: GtLTextStyles hintCaptionAptitudeOfEditor;
			id: #imageCaption.
	releaseChoices := self
			newChoices: GtLReleaseChoice formChoices
			id: #releaseChoice
			onSelect: [ :aKey | self chooseRelease: aKey ].
	releaseCaption := (self newWrappedText: '')
			id: #releaseCaption;
			yourself.
	releaseBoxHint := (self
			newWrappedText: 'The box holds the tag this rule gives now; a tag typed in it is a fixed tag.')
			aptitude: GtLTextStyles hintCaptionAptitudeOfEditor;
			id: #releaseBoxHint.
	imageEditor := self
			newEditor: #imageValue
			onChange: [ :aString | self imageTextChanged: aString ].
	imageSourcePane := self newBox
			id: #imageSourcePane;
			addChildren: {imageCaption.
					releaseChoices.
					releaseCaption.
					releaseBoxHint.
					imageEditor}.
	codePolicyChoices := self
			newChoices: (GtLFormChoices choicesUnder: GtLCodePolicy)
			id: #'code-policy'
			onSelect: [ :aChoice | request useCodePolicyChoice: aChoice ].
	codePolicyChoices children last constraintsDo: [ :c | c flow newLine: true ].
	codePolicyCaption := (self newWrappedText: '')
			id: #codePolicyCaption;
			yourself.
	windowChoices := (self
			newChoices: GtLWindowChoice formChoices
			onSelect: [ :aChoice | request useWindowChoice: aChoice ])
			layout: BlFlowLayout horizontal;
			hMatchParent;
			vFitContent;
			yourself.
	windowCaption := (self newWrappedText: '')
			id: #windowCaption;
			yourself.
	controlPortEditor := self
			newEditor: #controlPort
			onChange: [ :aString | self controlPortText: aString ].
	controlPortCaption := self newHintCaption
			id: #controlPortCaption;
			yourself.
	controlPortPane := self
			newPaneWith: {controlPortCaption.
					controlPortEditor}.
	self
		addChildren: {imageChoices.
				imageSourcePane.
				self newCodePolicyCaption.
				codePolicyChoices.
				codePolicyCaption.
				self newCaption: 'How the image runs (for every image source)'.
				self newCaption: 'Window'.
				windowChoices.
				windowCaption.
				controlPortPane}
]

{ #category : 'testing' }
GtLImageFieldElement >> isImageFieldVisible [
	^ imageEditor isVisible
]

{ #category : 'initialization' }
GtLImageFieldElement >> newCodePolicyCaption [
	"Its tooltip says what the code version in the texts below is."

	^ (self newCaption: 'Agent image code')
		id: #codePolicyTitle;
		addAptitude: (BrGlamorousWithExplicitTooltipAptitude
				content: [ (self newWrappedText: GtLAgentImageCode codeVersionExplanation)
						hExact: 420;
						padding: (BlInsets all: 6) ]);
		yourself
]

{ #category : 'validating' }
GtLImageFieldElement >> notesItShowsOf: aRequest [
	"The notes of a release source, which my release caption says already; the form leaves them out (GtLWorkSessionRequestElement>>#validate)."

	^ aRequest draftSpec imageSource formChoice = #release
		ifTrue: [ aRequest draftSpec imageSource notesFor: aRequest ]
		ifFalse: [ #() ]
]

{ #category : 'initialization' }
GtLImageFieldElement >> offerTheChoicesOf: aWorkbench [
	self
		showOnly: (aWorkbench formChoicesUnder: GtLImageSource)
			in: imageChoices
			prefix: '';
		showOnly: (aWorkbench formChoicesUnder: GtLCodePolicy)
			in: codePolicyChoices
			prefix: 'code-policy-'
]

{ #category : 'updating' }
GtLImageFieldElement >> refreshFields [
	self refreshImageSource.
	self selectChoice: request windowChoice key in: windowChoices.
	windowCaption text: request windowChoice caption.
	controlPortPane
		visibility: (self visibleIf: (request draftSpec serviceNamed: 'control') notNil).
	controlPortCaption
		text: (GtLTextStyles
				captionText: 'Control port'
				hint: 'empty: from ' , (request workbench settings portRangeTextOfKind: #control)).
	controlPortEditor
		text: ((request explicitPortForService: 'control')
				ifNil: [ '' ]
				ifNotNil: [ :aPort | aPort printString ])
]

{ #category : 'updating' }
GtLImageFieldElement >> refreshImageSource [
	self refreshImageSourceKeepingTheBoxBeingTyped: false
]

{ #category : 'updating' }
GtLImageFieldElement >> refreshImageSourceKeepingTheBoxBeingTyped: isKeepingTheTypedBox [
	"With the agent image code, whose default follows the image source (GtLImageSource>>#defaultCodePolicyIn:). The box shows the tag Create would take now (GtLWorkSessionRequest>>#resolvedImageSource), unless it is being typed in and isKeepingTheTypedBox; for a release, the choices say which rule gives it."

	| aSource |
	aSource := request resolvedImageSource.
	self refreshReleaseChoiceOf: aSource.
	self selectChoice: aSource formChoice in: imageChoices.
	(self toggle: #profile in: imageChoices)
		visibility: (self visibleIf: request profile template imageSource formChoice = #profile).
	imageCaption
		text: (aSource formChoice = #profile
				ifTrue: [ 'The profile''s image: ' , aSource printString ]
				ifFalse: [ (self labelOf: aSource formChoice in: GtLImageSource formChoices) , ': '
						, aSource formCaption ]).
	imageEditor visibility: (self visibleIf: aSource formChoice ~= #profile).
	(imageEditor text asString = aSource formText
		or: [ isKeepingTheTypedBox and: [ imageEditor isFocused ] ])
		ifFalse: [ imageEditor text: aSource formText ].
	self select: request codePolicy formChoice in: codePolicyChoices.
	codePolicyCaption text: request codePolicyOutcome
]

{ #category : 'updating' }
GtLImageFieldElement >> refreshReleaseChoiceOf: aResolvedSource [
	"The request's own rule, the workbench setting among them; the caption says which tag it gives now and where that is known from. Under a rule, the box shows the tag it gives now, and the hint above it says so."

	| isRelease aSource |
	isRelease := aResolvedSource formChoice = #release.
	aSource := request draftSpec imageSource.
	releaseChoices visibility: (self visibleIf: isRelease).
	releaseCaption visibility: (self visibleIf: isRelease).
	releaseBoxHint
		visibility: (self visibleIf: (isRelease and: [ aSource choice isFixedTag not ])).
	isRelease ifFalse: [ ^ self ].
	self select: aSource choice key in: releaseChoices.
	releaseCaption
		text: (aSource captionOfResolved: aResolvedSource in: request workbench)
]

{ #category : 'updating' }
GtLImageFieldElement >> refreshReleaseOf: aRequest [
	"Only the image source and what follows from it, so that text being typed in another box of mine, such as the control port, or in the box of the image source itself, stays as it is."

	request := aRequest.
	suppressed := true.
	[ self refreshImageSourceKeepingTheBoxBeingTyped: true ]
		ensure: [ suppressed := false ]
]

{ #category : 'accessing' }
GtLImageFieldElement >> releaseBoxHintText [
	^ releaseBoxHint visibility isGone
		ifTrue: [ '' ]
		ifFalse: [ releaseBoxHint text asString ]
]

{ #category : 'accessing' }
GtLImageFieldElement >> releaseCaptionText [
	^ releaseCaption text asString
]

{ #category : 'accessing' }
GtLImageFieldElement >> releaseChoice [
	^ (self activatedChoiceIn: releaseChoices)
		ifNotNil: [ :anId | (anId allButFirst: 'releaseChoice-' size) asSymbol ]
]

{ #category : 'accessing' }
GtLImageFieldElement >> summaryIn: aRequest [
	| aSource theParts |
	aSource := aRequest resolvedImageSource.
	theParts := OrderedCollection new.
	theParts
		add: (aSource formChoice = #profile
				ifTrue: [ aSource printString ]
				ifFalse: [ (self labelOf: aSource formChoice in: GtLImageSource formChoices)
						, (aSource formText ifEmpty: [ '' ] ifNotEmpty: [ :aText | ' ' , aText ]) ]);
		add: aRequest windowChoice summary.
	aRequest isDefaultCodePolicy
		ifFalse: [ theParts add: aRequest codePolicySummaryText ].
	(aRequest draftSpec serviceNamed: 'control')
		ifNotNil: [ theParts
				add: ((aRequest explicitPortForService: 'control')
						ifNil: [ 'control port allocated' ]
						ifNotNil: [ :aPort | 'control port ' , aPort printString ]) ].
	^ ' · ' join: theParts
]

{ #category : 'accessing' }
GtLImageFieldElement >> windowCaptionText [
	^ windowCaption text asString
]

{ #category : 'accessing' }
GtLImageFieldElement >> windowChoice [
	^ self activatedChoiceIn: windowChoices
]
