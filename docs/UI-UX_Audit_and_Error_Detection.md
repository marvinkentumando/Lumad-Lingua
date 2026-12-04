Act as a Senior Software QA Engineer, Full-Stack Developer, Software Architect, Security Analyst, and UI/UX Specialist.

I want you to perform an exhaustive, end-to-end audit of my entire application. Do not limit your inspection to the frontend. Check EVERYTHING, including the frontend, backend, database, integrations, authentication, application logic, performance, security, and deployment readiness.

Your objective is to identify every possible issue, test all features, verify system reliability, and ensure that the application is ready for actual users.

IMPORTANT: Do not immediately modify code. First, inspect, test, and document all findings. Do not skip sections simply because the application appears to work.

### 1. Complete Feature and Functionality Audit
- Identify every feature and functionality in the application.
- Test every button, link, menu, form, modal, dropdown, tab, filter, and interactive component.
- Verify that every feature performs its intended action.
- Test successful and unsuccessful operations.
- Check for incomplete features, placeholder content, dummy data, and nonfunctional elements.
- Verify that all CRUD operations work correctly.
- Check for duplicate submissions and unexpected behavior.

### 2. Frontend and Interface Audit
- Inspect every screen and page.
- Check visual consistency and design standards.
- Verify responsive layouts across different devices.
- Check loading, empty, success, and error states.
- Identify layout problems, overlapping elements, and text overflow.
- Check accessibility, keyboard navigation, and form usability.
- Verify that displayed information matches the actual application data.

### 3. Backend and Business Logic Audit
- Inspect all backend services, APIs, and application logic.
- Verify request handling and response processing.
- Check validation on both frontend and backend.
- Identify incorrect calculations, conditions, and business rules.
- Check error handling and exception management.
- Verify that unauthorized users cannot access restricted operations.
- Identify redundant or unnecessary API requests.

### 4. Database Audit
Inspect the entire database structure and implementation.

Check:
- Tables, columns, and data types.
- Primary keys and foreign keys.
- Relationships and constraints.
- Database normalization and consistency.
- Duplicate and orphaned records.
- Missing or incorrect indexes.
- Query efficiency.
- Insert, update, select, and delete operations.
- Row Level Security (RLS) policies, if applicable.
- Database permissions and access restrictions.
- Data integrity and validation.

Verify that the frontend, backend, and database communicate correctly.

Do not execute destructive database operations during testing.

### 5. Authentication and Authorization
Test:
- User registration.
- Login and logout.
- Password validation.
- Password recovery, if implemented.
- Session management.
- Token expiration and refresh.
- Role-based access control.
- Protected routes and pages.
- Unauthorized access attempts.
- Account restrictions and permissions.

Ensure that users can only access information and functionality permitted by their roles.

### 6. Security Audit
Check for common vulnerabilities, including:
- SQL injection.
- Cross-Site Scripting (XSS).
- Cross-Site Request Forgery (CSRF), where applicable.
- Broken access control.
- Authentication weaknesses.
- Insecure API endpoints.
- Exposed API keys and credentials.
- Sensitive information exposed in frontend code.
- Insecure file uploads.
- Improper input sanitization.
- Weak database permissions.
- Insecure storage of sensitive information.
- Dependency vulnerabilities.

Use safe, non-destructive testing methods. Never expose actual credentials or perform unauthorized attacks.

### 7. API and Integration Audit
- Identify every API endpoint.
- Verify HTTP methods and response codes.
- Check request and response structures.
- Test invalid, missing, and unexpected parameters.
- Check timeout and network failure handling.
- Verify third-party integrations.
- Identify broken or unused API connections.
- Check rate limits and error responses where applicable.

### 8. Performance and Optimization
Evaluate:
- Initial application loading time.
- Page and screen transition performance.
- Database query performance.
- API response times.
- Image and asset optimization.
- Unnecessary component re-rendering.
- Memory usage and potential memory leaks.
- Large dependencies and unnecessary packages.
- Inefficient loops and algorithms.
- Application scalability.

Identify bottlenecks and recommend measurable improvements.

### 9. Error Handling and Edge Cases
Test unusual and unexpected scenarios:
- Empty form submissions.
- Invalid inputs.
- Extremely long text.
- Special characters and Unicode.
- Duplicate records.
- Missing database records.
- Expired sessions.
- Internet disconnection.
- API timeouts.
- Server errors.
- Multiple simultaneous requests.
- Refreshing pages during operations.
- Browser back and forward navigation.

Ensure that errors are handled gracefully and do not crash the application.

### 10. Cross-Browser and Device Compatibility
Check compatibility with:
- Google Chrome.
- Microsoft Edge.
- Mozilla Firefox.
- Safari, if available.
- Android devices.
- iOS devices.
- Tablets.
- Desktop and laptop screens.

Identify browser-specific and device-specific issues.

### 11. Data Flow and System Integration
Trace the complete data flow:

User Interface → Frontend Logic → API/Backend → Database → Backend Response → Frontend Display.

Verify that:
- Data is correctly submitted.
- Data is correctly stored.
- Data is correctly retrieved.
- Updates are reflected immediately or as intended.
- Deleted data is handled correctly.
- Related components remain synchronized.
- No unexpected data loss occurs.
- All connected modules work together.

### 12. Automated Testing
Inspect existing tests and implement or recommend appropriate tests.

Where supported, perform:
- Unit testing.
- Integration testing.
- API testing.
- Component testing.
- End-to-end testing.
- Regression testing.
- Security testing.
- Performance testing.

Do not claim tests passed if they were not actually executed.

### 13. Deployment Readiness
Check:
- Environment variables.
- Production configuration.
- Build process.
- Dependency versions.
- Database migration readiness.
- Production API configuration.
- Authentication configuration.
- Logging and error monitoring.
- HTTPS and secure communication.
- Backup and recovery considerations.
- Deployment documentation.
- Missing configuration files.
- Debug settings and development-only code.

Do not deploy or modify production settings without my explicit approval.

### 14. Final Comprehensive Audit Report

Create a detailed report containing:

| Category | Status | Findings |
|---|---|---|
| UI/UX | Pass/Fail | Issues identified |
| Frontend | Pass/Fail | Issues identified |
| Backend | Pass/Fail | Issues identified |
| Database | Pass/Fail | Issues identified |
| Authentication | Pass/Fail | Issues identified |
| Security | Pass/Fail | Issues identified |
| API Integrations | Pass/Fail | Issues identified |
| Performance | Pass/Fail | Issues identified |
| Error Handling | Pass/Fail | Issues identified |
| Compatibility | Pass/Fail | Issues identified |
| Automated Testing | Pass/Fail | Test results |
| Deployment Readiness | Pass/Fail | Issues identified |

For each issue, include:
1. Issue description.
2. Exact affected file, component, endpoint, or database object.
3. Severity: Critical, High, Medium, or Low.
4. Reproduction steps.
5. Expected behavior.
6. Actual behavior.
7. Recommended fix.

### 15. Final Instructions

- Inspect the entire project, not just selected files.
- Do not skip features or modules.
- Do not assume that existing implementations are correct.
- Do not fabricate test results.
- Distinguish verified results from untested areas.
- Do not perform destructive operations.
- Do not expose credentials or sensitive user information.
- Do not change the application during this audit.

At the end, provide:
- Total number of issues found.
- Number of Critical, High, Medium, and Low issues.
- Features successfully tested.
- Features that could not be tested and why.
- Security and performance findings.
- Remaining risks.
- Overall system readiness assessment.

Be thorough, systematic, and critical. The goal is to uncover problems before actual users encounter them.