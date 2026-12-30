"
I am the field of the Image section of the New session form: where the work session's GT image comes from and how it runs.

I show the image sources the workbench offers, with the value the chosen one needs in a box right under them (a release tag, a path, a version; none for the profile's image), the agent image code (its three choices, {{gtClass:GtLCodePolicy}}), the window and, when the image has a control service, its port.
"
Class {
	#name : 'GtLImageFieldElement',
	#superclass : 'GtLRequestFieldElement',
	#instVars : [
		'imageChoices',
		'imageSourcePane',
		'imageCaption',
		'imageEditor',
		'codePolicyChoices',
		'codePolicyCaption',
		'windowChoices',
		'windowCaption',
		'controlPortPane',
		'controlPortCaption',
		'controlPortEditor'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'editing' }
GtLImageFieldElement >> chooseImage: aChoice [
	request
		useImageChoice: aChoice
		text: ((GtLImageSource formChoiceClassAt: aChoice)
				formDefaultTextIn: request workbench)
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
	request useImageChoice: request draftSpec imageSource formChoice text: aString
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
	imageEditor := self
			newEditor: #imageValue
			onChange: [ :aString | self imageTextChanged: aString ].
	imageSourcePane := self newBox
			id: #imageSourcePane;
			addChildren: {imageCaption.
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
	"With the agent image code, whose default follows the image source (GtLImageSource>>#defaultCodePolicyIn:)."

	| aSource |
	aSource := request draftSpec imageSource.
	self selectChoice: aSource formChoice in: imageChoices.
	(self toggle: #profile in: imageChoices)
		visibility: (self visibleIf: request profile template imageSource formChoice = #profile).
	imageCaption
		text: (aSource formChoice = #profile
				ifTrue: [ 'The profile''s image: ' , aSource printString ]
				ifFalse: [ (self labelOf: aSource formChoice in: GtLImageSource formChoices) , ': '
						, aSource formCaption ]).
	imageEditor visibility: (self visibleIf: aSource formChoice ~= #profile).
	imageEditor text asString = aSource formText
		ifFalse: [ imageEditor text: aSource formText ].
	self select: request codePolicy formChoice in: codePolicyChoices.
	codePolicyCaption text: request codePolicyOutcome
]

{ #category : 'updating' }
GtLImageFieldElement >> refreshReleaseOf: aRequest [
	"Only the image source and what follows from it, so that text being typed in another box of mine, such as the control port, stays as it is."

	request := aRequest.
	suppressed := true.
	[ self refreshImageSource ] ensure: [ suppressed := false ]
]

{ #category : 'accessing' }
GtLImageFieldElement >> summaryIn: aRequest [
	| aSource theParts |
	aSource := aRequest draftSpec imageSource.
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
