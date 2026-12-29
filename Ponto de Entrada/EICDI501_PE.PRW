#Include "Protheus.ch"
#Include 'TOPCONN.CH'

 //Ponto de entrada EICDI501 para manutenção do embarque/desembaraço.
User Function EICDI501() 

    Local cParam := IIF(Type("PARAMIXB") == "A", PARAMIXB[1], IIF(Type("PARAMIXB") == "C", PARAMIXB, ""))
    //Local lRet   := .T.
    //Local nI     := 0

    // Criação de botôes adicionais no browse
    If FunName() == "EICDI501" .And. cParam == "DI158_NFVAL_INI"
        SW6->(DBSetOrder(1))
        if SW6->(msseek(xFilial("SW6") + M->EW5_PO_NUM)) //SWD->WD_HAWK
            IF SW6->W6_XAPROV = '2' //--2 = Bloqueado
                fwAlertError("Não pode gerar nota por estar bloqueado na Tesouraria Internacional" + chr(13) + chr(13) +;
                    "Número do Pedido de Compra " + SW6->W6_PO_SIGA, "Bloqueio de PO")
                Return(.F.)
            Endif 
        Endif
 
    endif

return
 