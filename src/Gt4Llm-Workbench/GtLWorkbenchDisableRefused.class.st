"
I am signalled by disable while operations of the workbench run: disabling would leave them half done. My operations are the running ones; disableStoppingOperations cancels them first.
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
						collect: [ :each | each label , ' of ' , each workSession title asString ]))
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
