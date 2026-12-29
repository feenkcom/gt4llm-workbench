"
I am a playground on a work session's agent image: the code I evaluate runs in that image, through the work session's control channel.

Do it opens the answer (a remote object or a literal) in the next pane, as GT's playground does. Each evaluation is a {{gtClass:GtLImageEvaluation}} that runs in the background, so the workbench image never waits; my Results view lists them, the pending ones as evaluating. A failure in the agent image, a time-out, a closed channel or an image that does not respond is a failed result I keep and show, never a debugger in the workbench image.

A work session opens me with its action ""Open a playground on the image"" or from its Services view ({{gtMethod:GtLWorkSession>>#imagePlayground}}); a script uses {{gtMethod:GtLImagePlayground>>#evaluate:}}.
"
Class {
	#name : 'GtLImagePlayground',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'source',
		'results'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLImagePlayground class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'evaluating' }
GtLImagePlayground >> doItFrom: aButton [
	self
		evaluate: aButton phlow textViewContent asString
		thenDo: [ :anEvaluation | 
			BlTaskAction
				enqueueElement: aButton
				action: [ aButton phlow spawnObject: anEvaluation object ] ]
]

{ #category : 'evaluating' }
GtLImagePlayground >> evaluate: aString [
	^ self evaluate: aString thenDo: [ :anEvaluation |  ]
]

{ #category : 'evaluating' }
GtLImagePlayground >> evaluate: aString thenDo: aBlock [
	| anEvaluation |
	source := aString.
	anEvaluation := GtLImageEvaluation workSession: workSession source: aString.
	results addFirst: anEvaluation.
	anEvaluation start then: aBlock.
	^ anEvaluation
]

{ #category : 'views' }
GtLImagePlayground >> gtPlaygroundFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Playground';
		priority: 10;
		question: 'What does this code answer when it runs in the agent image?';
		aptitude: BrGlamorousCodeEditorAptitude;
		text: [ source ];
		styler: BrRBTextStyler new;
		actionButtonIcon: BrGlamorousVectorIcons playinspect
			id: #'image-playground-do-it'
			tooltip: 'Evaluate in the agent image (in the background) and inspect the result'
			action: [ :aButton | self doItFrom: aButton ]
]

{ #category : 'views' }
GtLImagePlayground >> gtResultsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Results';
		priority: 20;
		question: 'What did each evaluation in the agent image answer, or why did it fail?';
		items: [ results ];
		column: 'Source'
			text: [ :each | GtLAgentAnswer firstLineOf: each source ]
			width: 200;
		column: 'Result'
			text: [ :each | 
				each result
					ifNil: [ 'evaluating…' ]
					ifNotNil: [ :aResult | aResult printString ] ];
		send: [ :each | each object ];
		actionUpdateButton
]

{ #category : 'printing' }
GtLImagePlayground >> printOn: aStream [
	aStream
		nextPutAll: 'Playground on ';
		nextPutAll: workSession name;
		nextPutAll: (workSession imageController controlChannel
				ifNil: [ ' (no control channel)' ]
				ifNotNil: [ :aChannel | ' (control channel ' , aChannel port printString , ')' ])
]

{ #category : 'accessing' }
GtLImagePlayground >> results [
	"Source -> GtLRemoteResult, newest first."

	^ results
]

{ #category : 'initialization' }
GtLImagePlayground >> setWorkSession: aWorkSession [
	workSession := aWorkSession.
	source := 'Smalltalk imagePath'.
	results := OrderedCollection new
]

{ #category : 'accessing' }
GtLImagePlayground >> source [
	^ source
]

{ #category : 'accessing' }
GtLImagePlayground >> workSession [
	^ workSession
]
