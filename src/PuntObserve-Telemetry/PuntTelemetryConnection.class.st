"
PHARO-TEL-1, PHARO-TEL-2, PHARO-TEL-3, PHARO-TEL-4, PHARO-TEL-5: Private SQLite connection releases finalizer registration before deterministic close, preventing a later native double close. Object subclasses represent explicit service or value boundaries.

  PuntTelemetryConnection new class name
  >>> #PuntTelemetryConnection
"
Class {
	#name : 'PuntTelemetryConnection',
	#superclass : 'SQLite3Connection',
	#category : 'PuntObserve-Telemetry',
	#package : 'PuntObserve-Telemetry'
}

{ #category : 'public API - operating' }
PuntTelemetryConnection >> basicExecute: sql [
 "Steps to completion: incremental_vacuum answers a row for each page it frees."
 | statement |
 statement := self prepare: sql.
 [ [ statement step = 100 "SQLITE_ROW" ] whileTrue ] ifCurtailed: [ self discard: statement ].
 ^ statement finalize
]

{ #category : 'private' }
PuntTelemetryConnection >> discard: statement [
 "sqlite3_finalize repeats the step failure that is already unwinding, and the binding then skips clearing the freed pointer. Clear it here: deregistration can miss when another process changes the registry, and garbage collection would free the statement again and crash the VM."
 [ statement finalize ] on: Error do: [ :error | statement handle beNull. error return: nil ]
]

{ #category : 'public API - operating' }
PuntTelemetryConnection >> execute: sql with: parameters [
 | statement |
 statement := self prepare: sql.
 ^ [ statement execute: parameters ] ifCurtailed: [ self discard: statement ]
]

{ #category : 'public API - open/close' }
PuntTelemetryConnection >> forceClose [
 | handle |
 handle := dbHandle.
 handle ifNil: [ ^ self ].
 handle manualRelease.
 [ super forceClose ] ensure: [ handle beNull ]
]
