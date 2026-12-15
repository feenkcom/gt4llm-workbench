"
I am signalled by enable, enableAtNextStart and disable of GtLWorkbenchEnablement while a disabling of the workbench runs: its quit policy may still stop work sessions, and an enabled setting over a workbench that is being deactivated would refuse everything while saying it is enabled. Enable or disable again once the disabling ended.
"
Class {
	#name : 'GtLWorkbenchEnablementBusy',
	#superclass : 'Error',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkbenchEnablementBusy >> messageText [
	^ messageText
		ifNil: [ 'the workbench is being disabled in this image: enable or disable it again once that ended' ]
]
