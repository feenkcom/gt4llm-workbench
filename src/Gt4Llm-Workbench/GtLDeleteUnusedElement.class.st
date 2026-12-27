"
I am the content of the workbench's Delete unused sessions… dropdown ({{gtMethod:GtLWorkbench>>#gtDeleteUnusedActionFor:}}).

I show the work sessions nobody used for a week, the plan Delete runs on each, and Confirm.

Delete unused never loses work: a work session whose Delete is refused or would lose work is not deleted but listed as kept, with why, to be deleted one by one from its own menu. Confirm submits one Delete unused operation of the workbench for exactly the work sessions I showed ({{gtMethod:GtLWorkbench>>#deleteUnusedPlanOf:since:}}); each of its steps checks again that its work session was not used since and loses no work. Deleted work sessions go to the trash. After Confirm I show the summary of the operation and of each Delete it ran.
"
Class {
	#name : 'GtLDeleteUnusedElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workbench',
		'previewed',
		'kept',
		'since',
		'operation'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'private' }
GtLDeleteUnusedElement >> confirm [
	"One Delete unused operation of the workbench for the sessions shown, with the time they were found unused since: each child step checks again that its session was not used since and loses no work."

	operation := GtLOperationRequester
			value: 'actions menu'
			during: [ workbench
					submitWorkbenchPlan: (workbench
							deleteUnusedPlanOf: (previewed collect: [ :each | each key ]) asArray
							since: since) ].
	self removeChildren.
	self
		addChild: (self
				newLabel: (String cr
						join: {operation summary}
								, ((workbench childOperationsOf: operation) collect: [ :each | each summary ]))
				id: #deleted)
]

{ #category : 'private' }
GtLDeleteUnusedElement >> deletePlanOf: aWorkSession [
	^ (aWorkSession menuItems detect: [ :each | each key = #delete ] ifNone: [ nil ])
		ifNotNil: [ :anAction | anAction plan ]
]

{ #category : 'initialization' }
GtLDeleteUnusedElement >> initialize [
	super initialize.
	self
		hFitContent;
		vFitContent;
		cellSpacing: 4;
		padding: (BlInsets all: 8)
]

{ #category : 'private' }
GtLDeleteUnusedElement >> lossOf: aPlan [
	^ (aPlan steps detect: [ :each | each losesWork ]) intent
]

{ #category : 'private' }
GtLDeleteUnusedElement >> newBoldLabel: aString [
	^ BrLabel new
		aptitude: BrGlamorousLabelAptitude new bold;
		text: aString
]

{ #category : 'private' }
GtLDeleteUnusedElement >> newLabel: aString id: anId [
	^ BrLabel new
		aptitude: BrGlamorousLabelAptitude new;
		text: aString;
		id: anId
]

{ #category : 'accessing' }
GtLDeleteUnusedElement >> operation [
	"The Delete unused operation Confirm submitted, nil before."

	^ operation
]

{ #category : 'private' }
GtLDeleteUnusedElement >> preview [
	"Delete unused never loses work: a session whose plan loses work, or whose Delete is refused, is kept and listed with why."

	previewed := OrderedCollection new.
	kept := OrderedCollection new.
	since := workbench environment now - workbench unusedAge.
	GtLOperationRequester
		value: 'actions menu'
		during: [ (workbench unusedSince: since)
				do: [ :each | 
					(self deletePlanOf: each)
						ifNil: [ kept add: each -> 'it has no Delete' ]
						ifNotNil: [ :aPlan | 
							aPlan isRefused
								ifTrue: [ kept add: each -> aPlan summary ]
								ifFalse: [ aPlan losesWork
										ifTrue: [ kept add: each -> (self lossOf: aPlan) ]
										ifFalse: [ previewed add: each -> aPlan ] ] ] ] ]
]

{ #category : 'accessing' }
GtLDeleteUnusedElement >> previewedPlans [
	^ (previewed ifNil: [ #() ]) collect: [ :each | each value ]
]

{ #category : 'private' }
GtLDeleteUnusedElement >> showPlan [
	self preview.
	self removeChildren.
	kept
		ifNotEmpty: [ self
				addChild: (self
						newBoldLabel: 'Kept: Delete unused never loses work (delete them one by one from their menu):').
			kept
				do: [ :each | 
					self
						addChild: (self
								newLabel: each key name , ': ' , each value
								id: (#kept , each key name) asSymbol) ] ].
	previewed
		ifEmpty: [ ^ self
				addChild: (self
						newLabel: (kept
								ifEmpty: [ 'No work session is unused for a week.' ]
								ifNotEmpty: [ 'Nothing else is unused for a week.' ])
						id: #none) ].
	self
		addChild: (self newBoldLabel: 'Delete moves these work sessions to the trash:').
	previewed
		do: [ :each | 
			self
				addChild: (self newLabel: each key name id: (#unused , each key name) asSymbol) ].
	previewed
		do: [ :each | 
			self addChild: (self newBoldLabel: 'Delete of ' , each key name , ' runs:').
			each value steps
				withIndexDo: [ :aStep :anIndex | 
					self
						addChild: (self
								newLabel: anIndex printString , '. ' , (self stepText: aStep)
								id: (#planStep , anIndex printString , '-' , each key name) asSymbol) ] ].
	self
		addChild: (BrButton new
				aptitude: BrGlamorousButtonWithLabelAptitude new;
				label: 'Confirm: delete ' , previewed size printString , ' work sessions';
				id: #confirm;
				action: [ self confirm ])
]

{ #category : 'private' }
GtLDeleteUnusedElement >> stepText: aStep [
	^ aStep markerText
		ifEmpty: [ aStep label ]
		ifNotEmpty: [ :aMarker | aStep label , ' — ' , aMarker ]
]

{ #category : 'accessing' }
GtLDeleteUnusedElement >> workbench: aWorkbench [
	workbench := aWorkbench.
	self showPlan
]
