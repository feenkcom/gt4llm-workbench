"
I am the refusal to disable the workbench while its operations run, since disabling would leave them half done.

{{gtMethod:GtLWorkbenchEnablement>>#disable}} signals me; my messageText names the running operations, which {{gtMethod:GtLWorkbenchDisableRefused>>#operations}} answers. {{gtMethod:GtLWorkbenchActivation class>>#disableStoppingOperations}} cancels them first, then disables.
"
Class {
	#name : 'GtLWorkbenchDisableRefused',
	#superclass : 'Error',
	#instVars : [
		'operations'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'signalling' }
GtLWorkbenchDisableRefused class >> signalFor: theOperations [
	^ self new
		setOperations: theOperations;
		signal
]

{ #category : 'accessing' }
GtLWorkbenchDisableRefused >> messageText [
	^ 'the workbench is not disabled while operations run: '
		, (', '
				join: (operations
						collect: [ :each | 
							each label , ' of '
								, ((each isKindOf: GtLWorkSessionOperation)
										ifTrue: [ each workSession title asString ]
										ifFalse: [ 'the workbench' ]) ]))
		, '; GtLWorkbenchActivation disableStoppingOperations cancels them first'
]

{ #category : 'accessing' }
GtLWorkbenchDisableRefused >> operations [
	^ operations
]

{ #category : 'initialization' }
GtLWorkbenchDisableRefused >> setOperations: theOperations [
	operations := theOperations asArray
]
