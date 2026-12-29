#Include "Protheus.ch"
#Include 'TOPCONN.CH'

 //Disponibilizado o ponto de entrada EICDI158 que possibilita a manipulação 
 //das validações na inclusão e no estorno de uma nota fiscal de despesa.
User Function EICDI158() 

    Local cParam := IIF(Type("PARAMIXB") == "A", PARAMIXB[1], IIF(Type("PARAMIXB") == "C", PARAMIXB, ""))
  //  Local lRet   := .T.
    //Local nI     := 0

    // Criação de botôes adicionais no browse
    If FunName() == "EICDI158" .And. cParam == "DI158_NFVAL_INI"
        SW6->(DBSetOrder(1))
        if SW6->(msseek(WORKWD->WD_FILIAL + WORKWD->WD_HAWB))
            IF SW6->W6_XAPROV = '2' //--2 = Bloqueado
                fwAlertError("Não pode gerar nota por estar bloqueado na Tesouraria Internacional" + chr(13) + chr(13) +;
                    "Número da PO " + SW6->W6_PO_NUM, "Bloqueio de PO")
                    lRetDI158Val := .F.
                Return(lRetDI158Val)
            Endif 
        Endif
    endif
  
return
