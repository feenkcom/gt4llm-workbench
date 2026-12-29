"
I am the refusal to enable or disable the workbench, or to switch its folder, while a disabling of it runs.

{{gtClass:GtLWorkbenchEnablement}} signals me from every enable, enableIn: and disable ({{gtMethod:GtLWorkbenchEnablement>>#refuseWhileDisabling}}): the quit policy of the disabling may still stop work sessions, and enabling then would leave the setting on over a workbench that refuses everything. Enable or disable again once the disabling ended.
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
