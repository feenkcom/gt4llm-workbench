"
I am one step of a plan: its action, and the role the plan gives it.

The plan ({{gtClass:GtLPlan}}) fixes for each step: the action ({{gtClass:GtLAction}}); the role, a plain change, a guard (a step that checks a condition) or a commit point ({{gtMethod:GtLPlanStep>>#beCommitPoint}}), past which a failure no longer undoes the steps before it; whether a failure stops the plan (a best-effort step does not, {{gtMethod:GtLPlanStep>>#beBestEffort}}); the work the step loses, a text that makes the plan need a confirmation ({{gtMethod:GtLPlanStep>>#beLosingWork:}}); and the label and intent the plan shows. The role is mine and not the action's, so one action can play different roles in different plans. A step of an Undo names the recorded undo it runs ({{gtMethod:GtLPlanStep>>#undoes}}).

While the operation runs me, a {{gtClass:GtLOperationStep}} is what my action works with; a {{gtClass:GtLStepRun}} tells what became of me, live or read back.
"
Class {
	#name : 'GtLPlanStep',
	#superclass : 'Object',
	#instVars : [
		'index',
		'action',
		'role',
		'bestEffort',
		'losesWork',
		'label',
		'undoes',
		'intent'
	],
	#category : 'Gt4Llm-Operations-Plans',
	#package : 'Gt4Llm-Operations',
	#tag : 'Plans'
}

{ #category : 'instance creation' }
GtLPlanStep class >> fromRecord: aDictionary [
	^ self new
		setIndex: (aDictionary at: 'index') action: (GtLAction fromRecord: (aDictionary at: 'action'));
		role: (aDictionary at: 'role') asSymbol;
		bestEffort: (aDictionary at: 'bestEffort');
		losesWork: (aDictionary at: 'losesWork');
		label: (aDictionary at: 'label');
		undoes: (aDictionary at: 'undoes' ifAbsent: [ nil ]);
		intent: (aDictionary at: 'intent' ifAbsent: [ nil ]);
		yourself
]

{ #category : 'instance creation' }
GtLPlanStep class >> index: anIndex action: anAction [
	^ self new setIndex: anIndex action: anAction
]

{ #category : 'accessing' }
GtLPlanStep >> action [
	^ action
]

{ #category : 'converting' }
GtLPlanStep >> asRecord [
	^ OrderedDictionary new
		at: 'action' put: action asRecord;
		at: 'bestEffort' put: bestEffort;
		at: 'index' put: index;
		at: 'label' put: self label;
		at: 'losesWork' put: losesWork;
		at: 'role' put: role asString;
		in: [ :aRecord | undoes ifNotNil: [ aRecord at: 'undoes' put: undoes ] ];
		in: [ :aRecord | intent ifNotNil: [ aRecord at: 'intent' put: intent ] ];
		yourself
]

{ #category : 'policy' }
GtLPlanStep >> beBestEffort [
	bestEffort := true
]

{ #category : 'policy' }
GtLPlanStep >> beCommitPoint [
	role := #commitPoint
]

{ #category : 'policy' }
GtLPlanStep >> beLosingWork: aText [
	losesWork := aText
]

{ #category : 'accessing' }
GtLPlanStep >> bestEffort: aBoolean [
	bestEffort := aBoolean
]

{ #category : 'views' }
GtLPlanStep >> gtRecordFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Record';
		question: 'What is persisted of this step?';
		priority: 20;
		text: [ STONJSON toStringPretty: self asRecord ]
]

{ #category : 'accessing' }
GtLPlanStep >> index [
	^ index
]

{ #category : 'accessing' }
GtLPlanStep >> intent [
	"What I will do, in the words of a plan shown to the user; nil when my label says it."

	^ intent
]

{ #category : 'accessing' }
GtLPlanStep >> intent: aString [
	intent := aString
]

{ #category : 'testing' }
GtLPlanStep >> isBestEffort [
	^ bestEffort
]

{ #category : 'testing' }
GtLPlanStep >> isCommitPoint [
	^ role = #commitPoint
]

{ #category : 'accessing' }
GtLPlanStep >> label [
	^ label ifNil: [ action label ]
]

{ #category : 'accessing' }
GtLPlanStep >> label: aString [
	label := aString
]

{ #category : 'accessing' }
GtLPlanStep >> losesWork [
	^ losesWork
]

{ #category : 'accessing' }
GtLPlanStep >> losesWork: aTextOrNil [
	losesWork := aTextOrNil
]

{ #category : 'printing' }
GtLPlanStep >> printOn: aStream [
	aStream print: index; nextPutAll: '. '; nextPutAll: self label
]

{ #category : 'accessing' }
GtLPlanStep >> role [
	^ role
]

{ #category : 'accessing' }
GtLPlanStep >> role: aSymbol [
	role := aSymbol
]

{ #category : 'initialization' }
GtLPlanStep >> setIndex: anIndex action: anAction [
	index := anIndex.
	action := anAction.
	role := #change.
	bestEffort := false
]

{ #category : 'accessing' }
GtLPlanStep >> undoes [
	"For a step of an Undo: the recorded undo it runs, as 'operation id#seq', so an undo that ran done is no longer pending, whichever Undo ran it."

	^ undoes
]

{ #category : 'accessing' }
GtLPlanStep >> undoes: aString [
	undoes := aString
]
