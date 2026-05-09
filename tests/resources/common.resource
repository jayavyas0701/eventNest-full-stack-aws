*** Settings ***
Library    RequestsLibrary
Library    Collections
Library    String
Library    OperatingSystem

*** Variables ***
${BASE_URL}           http://localhost:5000/api
${FRONTEND_URL}       http://localhost:5173
${ADMIN_EMAIL}        aniket.naik.anil@gmail.com
${ADMIN_PASSWORD}     password123
${ORGANIZER_EMAIL}    organizer1@eventnest.com
${ORGANIZER_PASSWORD}    password123
${ATTENDEE_EMAIL}     attendee1@eventnest.com
${ATTENDEE_PASSWORD}  password123

*** Keywords ***
Create Session With Base URL
    Create Session    api    ${BASE_URL}    verify=False

Get Auth Token
    [Arguments]    ${email}    ${password}
    Create Session With Base URL
    ${body}=    Create Dictionary    email=${email}    password=${password}
    ${response}=    POST On Session    api    /auth/login    json=${body}
    Should Be Equal As Integers    ${response.status_code}    200
    ${token}=    Set Variable    ${response.json()['access_token']}
    RETURN    ${token}

Get Auth Headers
    [Arguments]    ${token}
    ${headers}=    Create Dictionary    Authorization=Bearer ${token}
    RETURN    ${headers}

Get Admin Token
    ${token}=    Get Auth Token    ${ADMIN_EMAIL}    ${ADMIN_PASSWORD}
    RETURN    ${token}

Get Organizer Token
    ${token}=    Get Auth Token    ${ORGANIZER_EMAIL}    ${ORGANIZER_PASSWORD}
    RETURN    ${token}

Get Attendee Token
    ${token}=    Get Auth Token    ${ATTENDEE_EMAIL}    ${ATTENDEE_PASSWORD}
    RETURN    ${token}
