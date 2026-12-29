"
I am one probe cycle of the workbench's monitor in its Beacon log: the tick, whether this image may write, the number of work sessions and of the monitor's errors.

The monitor emits me after it applied the setting writesBeaconLogs ({{gtMethod:GtLWorkbenchMonitor>>#signalCycleWriting:}}). I am a normal-operation signal ({{gtMethod:GtLMonitorCycleSignal class>>#gtNormalOperationSignal}}): a log that leaves those out leaves me out.
"
Class {
	#name : 'GtLMonitorCycleSignal',
	#superclass : 'GtLBeaconSignal',
	#category : 'Gt4Llm-Workbench-Beacon',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Beacon'
}

{ #category : 'testing' }
GtLMonitorCycleSignal class >> gtNormalOperationSignal [
	^ true
]
