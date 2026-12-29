"
I am a change of the ports the workbench reserved for a work session, in its Beacon log: allocated, reallocated, reserved or released, with the ports reserved for it after the change.

{{gtClass:GtLPortAllocator}} emits me outside its mutex, so a slow logger never holds up the ports of the other work sessions. I am a normal-operation signal ({{gtMethod:GtLPortSignal class>>#gtNormalOperationSignal}}).
"
Class {
	#name : 'GtLPortSignal',
	#superclass : 'GtLBeaconSignal',
	#category : 'Gt4Llm-Workbench-Beacon',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Beacon'
}

{ #category : 'testing' }
GtLPortSignal class >> gtNormalOperationSignal [
	^ true
]
