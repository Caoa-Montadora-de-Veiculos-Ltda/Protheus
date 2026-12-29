#INCLUDE "PROTHEUS.CH"


// {Protheus.doc} FA420CRI
// Ponto de entrada responsável por validar se um título pode ser incluído em processo de geração de arquivo CNAB (como remessa).
//
// @type User Function
// @author João Victor Guimarães
// @since 24/04/2025
// @version 1.0
//
// Funcionalidade:
// - Essa função é acionada antes da geração de arquivos como CNAB (remessa),
//   verificando se o título (registro da tabela SEA) já foi aprovado.
// - Se o campo contiver outro valor (ex: "B" de bloqueado),
//   a função impede a geração e exibe uma mensagem informativa para o usuário.

//
// Regras de negócio:
// - Permite a geração somente se o status for "A"(aprovado pela diretoria), "M"(coordenadores e diretoria) ou vazio.
USER FUNCTION FA420CRI()
    Local lRet := .F.
    
    IF (SEA->EA_APROVAC == "A" .OR. SEA->EA_APROVAC == "M" .OR. SEA->EA_APROVAC =="") .OR. FWIsInCallStack("U_F0102010") .OR. FWIsInCallStack("U_CAOCNABP") 
        lRet := .T.
    else
        cMsgInfo := "<br><b><font color="+"BLUE"+"> AVISO </b>"
        cMsgInfo += "<br><b><font color="+"BLUE"+"> Não Foi APROVADO "+chr(13)+chr(10)+" O Borderô  </font>"+"<font color="+"RED"+"> "+SEA->EA_NUMBOR+"</font><font color="+"BLUE"+"> Por favor, faça a aprovação antes de gerar!</b></font>"
        cMsgInfo += "<br>"
        cMsgInfo += "</html>
        ApMsgInfo(cMsgInfo)    
    ENDIF


RETURN lRet
