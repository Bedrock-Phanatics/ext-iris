/* This is a generated file, edit the .stub.php file instead.
 * Stub hash: 481f08a887b2e200afa8cbde68028f28dcb36fbb */

ZEND_BEGIN_ARG_INFO_EX(arginfo_class_Iris_Server___construct, 0, 0, 3)
	ZEND_ARG_TYPE_INFO(0, endpoint, IS_STRING, 0)
	ZEND_ARG_TYPE_INFO(0, port, IS_LONG, 0)
	ZEND_ARG_TYPE_INFO(0, maxConnections, IS_LONG, 0)
	ZEND_ARG_TYPE_INFO_WITH_DEFAULT_VALUE(0, caPem, IS_STRING, 1, "null")
	ZEND_ARG_TYPE_INFO_WITH_DEFAULT_VALUE(0, certPem, IS_STRING, 1, "null")
	ZEND_ARG_TYPE_INFO_WITH_DEFAULT_VALUE(0, keyPem, IS_STRING, 1, "null")
	ZEND_ARG_TYPE_INFO_WITH_DEFAULT_VALUE(0, peerSpkiHex, IS_STRING, 1, "null")
ZEND_END_ARG_INFO()

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_Iris_Server_poll, 0, 0, IS_VOID, 0)
ZEND_END_ARG_INFO()

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_Iris_Server_next, 0, 0, IS_ARRAY, 1)
ZEND_END_ARG_INFO()

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_Iris_Server_send, 0, 2, IS_LONG, 0)
	ZEND_ARG_TYPE_INFO(0, id, IS_LONG, 0)
	ZEND_ARG_TYPE_INFO(0, payload, IS_STRING, 0)
ZEND_END_ARG_INFO()

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_Iris_Server_acknowledged, 0, 1, IS_LONG, 0)
	ZEND_ARG_TYPE_INFO(0, id, IS_LONG, 0)
ZEND_END_ARG_INFO()

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_Iris_Server_close, 0, 2, IS_VOID, 0)
	ZEND_ARG_TYPE_INFO(0, id, IS_LONG, 0)
	ZEND_ARG_TYPE_INFO(0, drain, _IS_BOOL, 0)
ZEND_END_ARG_INFO()

#define arginfo_class_Iris_Server_flush arginfo_class_Iris_Server_poll

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_Iris_Server_fd, 0, 0, IS_LONG, 0)
ZEND_END_ARG_INFO()

#define arginfo_class_Iris_Server_timeoutMs arginfo_class_Iris_Server_fd

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_Iris_Server_wait, 0, 2, _IS_BOOL, 0)
	ZEND_ARG_TYPE_INFO(0, fd, IS_LONG, 0)
	ZEND_ARG_TYPE_INFO(0, timeoutMs, IS_LONG, 0)
ZEND_END_ARG_INFO()

#define arginfo_class_Iris_Server_shutdown arginfo_class_Iris_Server_poll

ZEND_METHOD(Iris_Server, __construct);
ZEND_METHOD(Iris_Server, poll);
ZEND_METHOD(Iris_Server, next);
ZEND_METHOD(Iris_Server, send);
ZEND_METHOD(Iris_Server, acknowledged);
ZEND_METHOD(Iris_Server, close);
ZEND_METHOD(Iris_Server, flush);
ZEND_METHOD(Iris_Server, fd);
ZEND_METHOD(Iris_Server, timeoutMs);
ZEND_METHOD(Iris_Server, wait);
ZEND_METHOD(Iris_Server, shutdown);

static const zend_function_entry class_Iris_Server_methods[] = {
	ZEND_ME(Iris_Server, __construct, arginfo_class_Iris_Server___construct, ZEND_ACC_PUBLIC)
	ZEND_ME(Iris_Server, poll, arginfo_class_Iris_Server_poll, ZEND_ACC_PUBLIC)
	ZEND_ME(Iris_Server, next, arginfo_class_Iris_Server_next, ZEND_ACC_PUBLIC)
	ZEND_ME(Iris_Server, send, arginfo_class_Iris_Server_send, ZEND_ACC_PUBLIC)
	ZEND_ME(Iris_Server, acknowledged, arginfo_class_Iris_Server_acknowledged, ZEND_ACC_PUBLIC)
	ZEND_ME(Iris_Server, close, arginfo_class_Iris_Server_close, ZEND_ACC_PUBLIC)
	ZEND_ME(Iris_Server, flush, arginfo_class_Iris_Server_flush, ZEND_ACC_PUBLIC)
	ZEND_ME(Iris_Server, fd, arginfo_class_Iris_Server_fd, ZEND_ACC_PUBLIC)
	ZEND_ME(Iris_Server, timeoutMs, arginfo_class_Iris_Server_timeoutMs, ZEND_ACC_PUBLIC)
	ZEND_ME(Iris_Server, wait, arginfo_class_Iris_Server_wait, ZEND_ACC_PUBLIC|ZEND_ACC_STATIC)
	ZEND_ME(Iris_Server, shutdown, arginfo_class_Iris_Server_shutdown, ZEND_ACC_PUBLIC)
	ZEND_FE_END
};

static zend_class_entry *register_class_Iris_Server(void)
{
	zend_class_entry ce, *class_entry;

	INIT_NS_CLASS_ENTRY(ce, "Iris", "Server", class_Iris_Server_methods);
	class_entry = zend_register_internal_class_with_flags(&ce, NULL, ZEND_ACC_FINAL|ZEND_ACC_NOT_SERIALIZABLE);


	zend_add_parameter_attribute(zend_hash_str_find_ptr(&class_entry->function_table, "__construct", sizeof("__construct") - 1), 5, ZSTR_KNOWN(ZEND_STR_SENSITIVEPARAMETER), 0);

	return class_entry;
}
