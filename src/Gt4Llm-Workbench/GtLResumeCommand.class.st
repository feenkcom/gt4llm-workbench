"
I am ""resume in a terminal"" of a work session, as an object.

I hold the resume line of its current conversation, the agent folder it runs in, the names of the environment variables it gets (never their values, which can be secrets), and the operation the workbench runs for it.

The Overview row Resume in a terminal opens me. Copy gives the line to run by hand. Run does it the workbench's way, as an operation with its steps and trace: Continue the conversation in a running image, else Start and continue when the image is stopped, in Terminal: in a work session that runs its agent elsewhere, the start that first changes it to Terminal ({{gtMethod:GtLResumeCommand>>#chooseAction}}). I make that plan once, when I am made, so my Plan view shows the plan Run submits, and the submissions refuse it when another operation made it stale.
"
Class {
	#name : 'GtLResumeCommand',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'action',
		'plan'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLResumeCommand class >> runKinds [
	^ #(#continueConversation #startAndContinue)
]

{ #category : 'instance creation' }
GtLResumeCommand class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'accessing' }
GtLResumeCommand >> action [
	^ action
]

{ #category : 'accessing' }
GtLResumeCommand >> chooseAction [
	"Continue the conversation in a running image, Start and continue in a stopped one, in a terminal: in a work session that runs its agent elsewhere, the item that first changes it to Terminal; refused with its reason otherwise."

	| theActions |
	theActions := workSession menuItems
			select: [ :each | 
				each runModeChoice
					= (workSession runMode formChoice = #terminal
							ifTrue: [ nil ]
							ifFalse: [ #terminal ]) ].
	^ (self class runKinds
		collect: [ :aKey | theActions detect: [ :each | each key = aKey ] ifNone: [ nil ] ])
		detect: [ :each | each notNil and: [ each isAllowed ] ]
		ifNone: [ theActions detect: [ :each | each key = self class runKinds first ] ]
]

{ #category : 'accessing' }
GtLResumeCommand >> conversation [
	^ workSession agent currentConversation
]

{ #category : 'accessing' }
GtLResumeCommand >> directory [
	^ workSession agentFolder ifNotNil: [ :aFolder | aFolder directory ]
]

{ #category : 'accessing' }
GtLResumeCommand >> environmentNames [
	"Names only: values can be secrets."

	^ workSession resolvedAgentEnvironment keys asSortedCollection asArray
]

{ #category : 'views' }
GtLResumeCommand >> gtCommandFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Command';
		priority: 10;
		question: 'What does resuming this conversation in a terminal run, in which folder, with which environment, and what does Run do here?';
		items: [ {'Line' -> self line.
				'Folder' -> self directory.
				'Environment' -> self environmentNames.
				'Conversation' -> self conversation.
				'Run' -> self action} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 110;
		column: 'Value' text: [ :each | self textOf: each ];
		send: [ :each | each value ]
]

{ #category : 'actions' }
GtLResumeCommand >> gtCopyActionFor: anAction [
	<gtAction>
	^ anAction button
		icon: BrGlamorousVectorIcons clipboard;
		tooltip: 'Copy the resume line, to run it in a terminal by hand';
		id: #'resume-command-copy';
		priority: 2;
		action: [ Clipboard clipboardText: (self line ifNil: [ '' ]) ]
]

{ #category : 'views' }
GtLResumeCommand >> gtPlanFor: aView [
	<gtView>
	^ aView forward
		title: 'Plan';
		priority: 15;
		question: 'Which steps will Run take to continue the conversation, and does it ask before it runs?';
		object: [ plan ];
		view: #gtPlanFor:
]

{ #category : 'actions' }
GtLResumeCommand >> gtRunActionFor: anAction [
	<gtAction>
	^ anAction button
		icon: BrGlamorousVectorIcons play;
		label: 'Run';
		tooltip: 'Continue the conversation through the workbench (Continue the conversation, or Start and continue when the image is stopped), traced';
		id: #'resume-command-run';
		priority: 1;
		action: [ :aButton | 
			| anOperation |
			anOperation := self runFrom: aButton.
			anOperation isPlan ifFalse: [ aButton phlow spawnObject: anOperation ] ]
]

{ #category : 'accessing' }
GtLResumeCommand >> line [
	^ workSession agent resumeLine
]

{ #category : 'accessing' }
GtLResumeCommand >> plan [
	"The operation Run submits, built when I was made."

	^ plan
]

{ #category : 'printing' }
GtLResumeCommand >> printOn: aStream [
	aStream nextPutAll: (self line ifNil: [ 'no conversation to resume' ])
]

{ #category : 'running' }
GtLResumeCommand >> runFrom: anElement [
	"Submits the plan shown; a plan that needs confirmation opens with its Run instead."

	plan plan needsConfirmation
		ifTrue: [ anElement phlow spawnObject: plan.
			^ plan ].
	^ action submitPlan: plan from: anElement
]

{ #category : 'initialization' }
GtLResumeCommand >> setWorkSession: aWorkSession [
	"The action and its plan are decided once: the Plan tab shows the plan Run submits, and a plan made stale by another operation is refused by the submissions."

	workSession := aWorkSession.
	action := self chooseAction.
	plan := GtLOperationRequester value: 'resume command' during: [ action plan ]
]

{ #category : 'views' }
GtLResumeCommand >> textOf: anAssociation [
	anAssociation key = 'Environment' ifTrue: [ ^ ', ' join: anAssociation value ].
	anAssociation key = 'Run'
		ifTrue: [ ^ anAssociation value label
				, (anAssociation value refusalReason
						ifNil: [ '' ]
						ifNotNil: [ :aReason | ' · refused: ' , aReason ]) ].
	^ anAssociation value
		ifNil: [ '' ]
		ifNotNil: [ :aValue | aValue gtDisplayString ]
]

{ #category : 'accessing' }
GtLResumeCommand >> workSession [
	^ workSession
]
